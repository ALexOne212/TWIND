import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/route_generator.dart';
import '../../core/services/routing_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';

import '../../core/l10n/l10n.dart';
/// "Удиви меня" — route generator. Picks a shape, length and style from the
/// device's own algorithm, then snaps the loop to real roads with OSRM and
/// can save it as the rider's own route.
class SurpriseScreen extends ConsumerStatefulWidget {
  const SurpriseScreen({super.key});

  @override
  ConsumerState<SurpriseScreen> createState() => _SurpriseScreenState();
}

class _SurpriseScreenState extends ConsumerState<SurpriseScreen> {
  String _styleId = 'twisty';
  double _targetKm = 60;
  late GeneratedRoute _route;
  int _seed = 3;
  final RoutingService _routing = const RoutingService();
  List<GeoPoint>? _roadPoints;
  double? _roadKm;
  int? _roadMin;
  bool _routingBusy = false;
  int _rollId = 0;

  @override
  void initState() {
    super.initState();
    _rollOffline();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _snapToRoads();
    });
  }

  GeoPoint get _start => ref.read(appControllerProvider).me.pos;

  void _rollOffline() {
    _rollId++;
    _routingBusy = false;
    _roadPoints = null;
    _roadKm = null;
    _roadMin = null;
    _route = generateSurpriseRoute(
      styleId: _styleId,
      targetKm: _targetKm,
      seed: _seed,
      start: _start,
    );
  }

  Future<void> _snapToRoads() async {
    final id = _rollId;
    final pts = List<GeoPoint>.from(_route.points);
    if (pts.length < 2) return;
    setState(() => _routingBusy = true);
    final res = await _routing.route(pts);
    if (!mounted || id != _rollId) return;
    setState(() {
      _routingBusy = false;
      if (res != null) {
        _roadPoints = res.points;
        _roadKm = res.distanceKm;
        _roadMin = res.durationMin;
      }
    });
  }

  void _surprise() {
    final now = DateTime.now().microsecondsSinceEpoch;
    setState(() {
      _seed = (_seed + 1 + now % 7) % 100000;
      _rollOffline();
    });
    _snapToRoads();
  }

  void _save() {
    final onRoads = _roadPoints != null;
    final points = onRoads
        ? List<GeoPoint>.from(_roadPoints!)
        : List<GeoPoint>.from(_route.points);
    final desc =
        _route.description +
        (onRoads
            ? tr(' Трек проложен по дорогам OSRM.')
            : tr(' Трек — схема по прямой: OSRM недоступен.'));
    final r = ref
        .read(appControllerProvider.notifier)
        .createRoute(
          title: _route.title,
          description: desc,
          difficulty: _route.style.difficulty,
          points: points,
          tags: _route.style.tags,
          coverAsset: _route.coverAsset,
          distanceKm: _roadKm,
          durationMin: _roadMin,
        );
    showSnack(context, tr('Маршрут «{0}» сохранён · +20 XP', [_route.title]));
    context.pushReplacement('/route/${r.id}');
  }

  @override
  Widget build(BuildContext context) {
    final route = _route;
    final pts = _roadPoints ?? route.points;
    final km = _roadKm ?? route.distanceKm;
    final minutes = _roadMin ?? route.durationMin;
    final onRoads = _roadPoints != null;
    return AppPage(
      title: tr('Удиви меня'),
      subtitle: tr('Генератор маршрута · реальные дороги OSRM'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: SizedBox(
              height: 250,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  RideMap(
                    bounds: GeoBounds.fromPoints(pts, pad: 0.22),
                    fitAll: true,
                    interactive: false,
                    polylines: [
                      RidePolyline(
                        points: pts,
                        color: onRoads ? AppColors.green : AppColors.purple,
                        width: 8,
                      ),
                    ],
                    markers: [
                      if (pts.isNotEmpty)
                        RideMarker(
                          id: 'start',
                          position: pts.first,
                          child: const MapPin(
                            icon: Icons.flag_rounded,
                            color: AppColors.green,
                            size: 38,
                            selected: true,
                          ),
                        ),
                    ],
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: StatusPill(
                      route.style.label,
                      color: AppColors.purple,
                      icon: Icons.auto_awesome_rounded,
                    ),
                  ),
                  Positioned(
                    right: 12,
                    top: 12,
                    child: StatusPill(
                      _routingBusy
                          ? tr('Прокладываем по дорогам…')
                          : onRoads
                          ? tr('По дорогам OSRM')
                          : tr('Схема по прямой'),
                      color: onRoads ? AppColors.green : AppColors.orange,
                      icon: Icons.alt_route_rounded,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 10, 12, 10),
                      decoration: BoxDecoration(
                        color: AppColors.bg.withValues(alpha: 0.86),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.stroke),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '«${route.title}»',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.display(
                                    14,
                                    weight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '${formatKm(km)} · ~${formatMinutes(minutes)} · ${difficultyLabel(route.style.difficulty)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: AppText.body(
                                    12,
                                    color: AppColors.textDim,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          RoundIconButton(
                            icon: Icons.casino_outlined,
                            color: AppColors.purple,
                            onTap: _surprise,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
           FieldLabel(tr('Стиль поездки')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final s in SurpriseStyle.all)
                TagPill(
                  s.label,
                  icon: _styleIcon(s.id),
                  color: AppColors.purple,
                  filled: s.id == _styleId,
                onTap: () {
                  setState(() {
                    _styleId = s.id;
                    _rollOffline();
                  });
                  _snapToRoads();
                },
                ),
            ],
          ),
          FieldLabel(tr('Длина маршрута'), hint: tr('{0} км', [_targetKm.round()])),
          Slider(
            value: _targetKm,
            min: 20,
            max: 240,
            divisions: 22,
            label: tr('{0} км', [_targetKm.round()]),
            onChanged: (v) => setState(() {
              _targetKm = v;
              _rollOffline();
            }),
            onChangeEnd: (_) => _snapToRoads(),
          ),
          Row(
            children: [
              Text(
                tr('20 км'),
                style: AppText.mono(11, color: AppColors.textFaint),
              ),
              const Spacer(),
              Text(
                tr('240 км'),
                style: AppText.mono(11, color: AppColors.textFaint),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            tr('Петля строится от вашей текущей точки: опорные точки кольца прокладываются по реальным дорогам через OSRM. Если сервер недоступен, остаётся схема по прямой ({0}). Это идея для поездки — проверьте покрытие, погоду и свой уровень перед выездом.', [route.style.label.toLowerCase()]),
            style: AppText.body(13, color: AppColors.textDim, height: 1.45),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: tr('Удивить ещё раз'),
            icon: Icons.auto_awesome_rounded,
            gradient: AppColors.purpleGradient,
            onPressed: _surprise,
          ),
          const SizedBox(height: 10),
          PrimaryButton(
            label: tr('Сохранить маршрут · +20 XP'),
            icon: Icons.bookmark_add_outlined,
            gradient: const LinearGradient(
              colors: [Color(0xFF2BBE84), Color(0xFF1D9A6A)],
            ),
            onPressed: _save,
          ),
          const SizedBox(height: 12),
           InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.green,
            title: tr('Спокойный темп'),
            text: tr('Расчётное время дано для средней скорости 42 км/ч. Генератор не подбирает «самый быстрый» маршрут и не оценивает его по скорости.'),
          ),
        ],
      ),
    );
  }

  IconData _styleIcon(String id) {
    switch (id) {
      case 'twisty':
        return Icons.turn_sharp_right_rounded;
      case 'nature':
        return Icons.park_rounded;
      case 'city':
        return Icons.location_city_rounded;
      case 'highway':
        return Icons.add_road_rounded;
      default:
        return Icons.route_rounded;
    }
  }
}
