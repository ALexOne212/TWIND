import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/location_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/geo.dart';
import '../../core/utils/gamification.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';

import '../../core/l10n/l10n.dart';

/// TWIND RIDE — trip computer that records real trips by GPS (geolocator)
/// and awards +20 XP once a trip is saved. No rewards are ever given for
/// speed: the gauge is informational only.
class RideModeScreen extends ConsumerStatefulWidget {
  const RideModeScreen({super.key});

  @override
  ConsumerState<RideModeScreen> createState() => _RideModeScreenState();
}

class _RideModeScreenState extends ConsumerState<RideModeScreen> {
  final LocationService _loc = const LocationService();
  Timer? _ticker;
  StreamSubscription<GpsFix>? _gpsSub;
  DateTime? _lastFixAt;

  bool _running = false;
  bool _paused = false;
  bool _starting = false;

  DateTime? _startedAt;
  DateTime? _resumedAt;
  int _elapsedBase = 0;
  int _elapsedSec = 0;

  final List<GeoPoint> _track = [];

  double _distanceKm = 0;
  double _speedKmh = 0;
  double _maxSpeedKmh = 0;

  double get _avgSpeedKmh =>
      _elapsedSec > 0 ? _distanceKm / (_elapsedSec / 3600) : 0;

  @override
  void dispose() {
    _ticker?.cancel();
    _gpsSub?.cancel();
    super.dispose();
  }

  void _tickTimer(Timer _) {
    if (!mounted || !_running || _paused) return;
    setState(() {
      final resumed = _resumedAt ?? DateTime.now();
      _elapsedSec = _elapsedBase + DateTime.now().difference(resumed).inSeconds;
    });
  }

  Future<void> _startReal() async {
    if (_starting) return;
    setState(() => _starting = true);
    final pos = await _loc.currentPosition();
    if (!mounted) return;
    if (pos == null) {
      setState(() => _starting = false);
      showSnack(
        context,
        tr(
          'GPS недоступен: нет разрешения или сигнала. Разрешите доступ к геолокации и попробуйте снова.',
        ),
      );
      return;
    }
    _gpsSub?.cancel();
    _lastFixAt = null;
    _gpsSub = _loc.positionStream().listen(_onFix, onError: (Object _) {});
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(milliseconds: 500), _tickTimer);
    setState(() {
      _starting = false;
      _running = true;
      _paused = false;
      _startedAt = DateTime.now();
      _resumedAt = DateTime.now();
      _elapsedBase = 0;
      _elapsedSec = 0;
      _track
        ..clear()
        ..add(pos);
      _distanceKm = 0;
      _speedKmh = 0;
      _maxSpeedKmh = 0;
    });
  }

  void _onFix(GpsFix fix) {
    if (!mounted || !_running || _paused) return;
    final now = DateTime.now();
    setState(() {
      final last = _track.isEmpty ? null : _track.last;
      final segKm = last == null ? 0.0 : haversineKm(last, fix.pos);
      if (last == null || segKm >= 0.003) {
        _track.add(fix.pos);
        _distanceKm = polylineKm(_track);
        final dtH = _lastFixAt == null
            ? 0.0
            : now.difference(_lastFixAt!).inMilliseconds / 3600000;
        if (fix.speedKmh > 0) {
          _speedKmh = fix.speedKmh;
        } else if (dtH > 0.0001) {
          _speedKmh = segKm / dtH;
        }
        _maxSpeedKmh = math.max(_maxSpeedKmh, _speedKmh);
        _lastFixAt = now;
      }
      final resumed = _resumedAt ?? now;
      _elapsedSec = _elapsedBase + now.difference(resumed).inSeconds;
    });
  }

  void _togglePause() {
    if (!_running) return;
    setState(() {
      if (_paused) {
        _paused = false;
        _resumedAt = DateTime.now();
        _lastFixAt = null;
      } else {
        _elapsedBase = _elapsedSec;
        _paused = true;
        _speedKmh = 0;
      }
    });
  }

  void _finishRide() {
    if (!_running) return;
    _ticker?.cancel();
    _ticker = null;
    _gpsSub?.cancel();
    _gpsSub = null;
    final km = _distanceKm;
    final secs = _elapsedSec;
    final maxSpd = _maxSpeedKmh;
    final started = _startedAt ?? DateTime.now();
    final state = ref.read(appControllerProvider);
    final ctrl = ref.read(appControllerProvider.notifier);
    final active = state.routeById(state.activeRouteId);

    final track = List<GeoPoint>.from(_track);
    final title = active != null ? active.title : tr('Свободная поездка');

    setState(() {
      _running = false;
      _paused = false;
      _starting = false;
      _track.clear();
      _distanceKm = 0;
      _speedKmh = 0;
      _maxSpeedKmh = 0;
      _elapsedSec = 0;
      _elapsedBase = 0;
      _startedAt = null;
    });

    if (km < 0.05) {
      showSnack(context, tr('Поездка слишком короткая — запись не сохранена'));
      return;
    }

    final trip = ctrl.addTrip(
      title: title,
      startedAt: started,
      distanceKm: km,
      durationSec: math.max(1, secs),
      maxSpeedKmh: maxSpd,
      points: track,
      note: active != null
          ? tr('Записано в TWIND RIDE по маршруту «{0}».', [active.title])
          : tr('Записано в TWIND RIDE по GPS.'),
    );
    context.push('/trip/${trip.id}');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final me = state.me;
    return Scaffold(
      backgroundColor: AppColors.bg,
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 28),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 0),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'TWIND RIDE',
                          style: AppText.display(22, weight: FontWeight.w800),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          tr('Поездка · {0}', [
                            me.bike.isEmpty
                                ? tr('мотоцикл не указан')
                                : me.bike,
                          ]),
                          style: AppText.body(
                            12,
                            color: AppColors.textDim,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  RoundIconButton(
                    icon: Icons.route_rounded,
                    color: AppColors.orange,
                    onTap: () => context.go('/map'),
                  ),
                ],
              ),
            ),
            // ---------------------------------------------------------- gauge
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                decoration: BoxDecoration(
                  color: AppColors.card,
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: AppColors.stroke),
                ),
                child: Column(
                  children: [
                    SizedBox(
                      height: 204,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(240, 204),
                            painter: _SpeedGaugePainter(
                              value: _speedKmh,
                              max: 160,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${_speedKmh.round()}',
                                  style: AppText.display(
                                    56,
                                    weight: FontWeight.w800,
                                    letterSpacing: -2,
                                    height: 1.0,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  tr('км/ч'),
                                  style: AppText.body(
                                    13,
                                    color: AppColors.textDim,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  tr('средняя {0}', [formatKmh(_avgSpeedKmh)]),
                                  style: AppText.body(
                                    11.5,
                                    color: AppColors.textFaint,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: StatTile(
                            value: formatDuration(_elapsedSec),
                            label: tr('Время'),
                            icon: Icons.timer_outlined,
                            accent: AppColors.info,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatTile(
                            value: formatKm(_distanceKm),
                            label: tr('Дистанция'),
                            icon: Icons.route_rounded,
                            accent: AppColors.orange,
                            compact: true,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StatTile(
                            value: formatKmh(_maxSpeedKmh),
                            label: tr('Максимум'),
                            icon: Icons.speed_rounded,
                            accent: AppColors.purple,
                            compact: true,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // ------------------------------------------------------- controls
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: _running
                  ? Row(
                      children: [
                        Expanded(
                          child: GhostButton(
                            label: _paused ? tr('ПРОДОЛЖИТЬ') : tr('ПАУЗА'),
                            icon: _paused
                                ? Icons.play_arrow_rounded
                                : Icons.pause_rounded,
                            onPressed: _togglePause,
                            height: 56,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PrimaryButton(
                            label: tr('СТОП'),
                            icon: Icons.stop_rounded,
                            height: 56,
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFF7A3D), Color(0xFFE23B0F)],
                            ),
                            onPressed: _finishRide,
                          ),
                        ),
                      ],
                    )
                  : PrimaryButton(
                      label: _starting
                          ? tr('Определяем позицию…')
                          : tr('СТАРТ'),
                      icon: _starting
                          ? Icons.my_location_rounded
                          : Icons.play_arrow_rounded,
                      height: 58,
                      onPressed: _starting ? null : _startReal,
                    ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
              child: InfoBanner(
                icon: Icons.safety_check_rounded,
                color: AppColors.green,
                title: _running
                    ? tr('Идёт запись по GPS')
                    : tr('Безопасность превыше всего'),
                text: _running
                    ? tr(
                        'Телефон можно убрать в карман: запись идёт, пока приложение открыто. Не взаимодействуйте с экраном в движении.',
                      )
                    : tr(
                        'TWIND не награждает за скорость. +{0} XP начисляется за реальную поездку, записанную по GPS, и только после нажатия «СТОП».',
                        [Xp.tripReal],
                      ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
              child: Text(
                tr('Записано поездок: {0}. История — в разделе «Статистика».', [
                  state.trips.length,
                ]),
                textAlign: TextAlign.center,
                style: AppText.body(
                  11.5,
                  color: AppColors.textFaint,
                  height: 1.4,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpeedGaugePainter extends CustomPainter {
  _SpeedGaugePainter({required this.value, required this.max});
  final double value;
  final double max;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2 - 18;
    const startAngle = math.pi * 0.75;
    const sweep = math.pi * 1.5;
    final rect = Rect.fromCircle(center: center, radius: radius);

    // Ambient glow
    final glow = Paint()
      ..shader = RadialGradient(
        colors: [
          AppColors.orange.withValues(alpha: 0.14),
          AppColors.orange.withValues(alpha: 0.0),
        ],
      ).createShader(rect)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawCircle(center, radius, glow);

    // Track
    canvas.drawArc(
      rect,
      startAngle,
      sweep,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round
        ..color = AppColors.cardHi2,
    );

    // Ticks
    for (var i = 0; i <= 16; i++) {
      final a = startAngle + sweep * i / 16;
      final dir = Offset(math.cos(a), math.sin(a));
      final major = i % 4 == 0;
      final outer = center + dir * (radius - 24);
      final inner = center + dir * (radius - (major ? 36 : 30));
      canvas.drawLine(
        inner,
        outer,
        Paint()
          ..color = (major ? AppColors.textDim : AppColors.textFaint)
              .withValues(alpha: major ? 0.7 : 0.45)
          ..strokeWidth = major ? 2.2 : 1.2
          ..strokeCap = StrokeCap.round,
      );
    }

    // Value arc
    final t = (value / max).clamp(0.0, 1.0).toDouble();
    if (t > 0.004) {
      final arcPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 13
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          colors: const [
            AppColors.orange,
            AppColors.orangeLight,
            AppColors.green,
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ).createShader(rect);
      canvas.drawArc(rect, startAngle, sweep * t, false, arcPaint);
      final knobAngle = startAngle + sweep * t;
      final knob =
          center + Offset(math.cos(knobAngle), math.sin(knobAngle)) * radius;
      canvas.drawCircle(
        knob,
        13,
        Paint()
          ..color = AppColors.orange.withValues(alpha: 0.35)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
      canvas.drawCircle(knob, 6.5, Paint()..color = Colors.white);
    }

    // Scale labels 0 / 80 / 160
    void label(String text, double angle) {
      final p =
          center + Offset(math.cos(angle), math.sin(angle)) * (radius - 52);
      final tp = TextPainter(
        text: TextSpan(
          text: text,
          style: const TextStyle(
            fontFamily: 'JetBrainsMono',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textFaint,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p - Offset(tp.width / 2, tp.height / 2));
    }

    label('0', startAngle);
    label('${(max / 2).round()}', startAngle + sweep / 2);
    label('${max.round()}', startAngle + sweep);
  }

  @override
  bool shouldRepaint(covariant _SpeedGaugePainter old) =>
      old.value != value || old.max != max;
}
