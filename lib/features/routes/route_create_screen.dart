import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/location_service.dart';
import '../../core/services/routing_service.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../core/utils/geo.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';

import '../../core/l10n/l10n.dart';

const _difficulties = <String>['easy', 'medium', 'hard'];
List<String> get _tagSuggestions => <String>[
  tr('Панорамы'),
  tr('Новичкам'),
  tr('Выходные'),
  tr('Ночь'),
  tr('Кофе'),
  tr('Серпантин'),
];

/// Route builder: tap points on the map, get distance and time (OSRM roads
/// with a straight-line fallback), then save a personal route. Everything is
/// stored locally.
class RouteCreateScreen extends ConsumerStatefulWidget {
  const RouteCreateScreen({super.key});

  @override
  ConsumerState<RouteCreateScreen> createState() => _RouteCreateScreenState();
}

class _RouteCreateScreenState extends ConsumerState<RouteCreateScreen> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final List<GeoPoint> _points = [];
  final Set<String> _tags = {};
  String _difficulty = 'medium';
  int _coverIndex = 6;
  List<GeoPoint>? _roadPoints;
  double? _roadKm;
  int? _roadMin;
  bool _routingBusy = false;
  bool _locatingMe = false;
  bool _meLocated = false;
  GeoPoint? _focusPos;
  int _focusNonce = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _locateMe(silent: true);
    });
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  /// Requests the device position (asking for permission when needed) and
  /// centres the builder map on the rider.
  Future<void> _locateMe({bool silent = false}) async {
    if (_locatingMe) return;
    _locatingMe = true;
    final res = await ref.read(locationServiceProvider).locate();
    if (!mounted) return;
    _locatingMe = false;
    final pos = res.pos;
    if (pos == null) {
      if (!silent) {
        showSnack(
          context,
          tr(
            'Не удалось определить вашу позицию. Поставьте точки нажатием на карту.',
          ),
        );
      }
      return;
    }
    ref.read(appControllerProvider.notifier).setMyPosition(pos);
    setState(() {
      _meLocated = true;
      _focusPos = pos;
      _focusNonce++;
    });
  }

  /// Adds the rider's real position as the route start (never a shifted
  /// point). Falls back to a previously saved real position if the GPS is
  /// silent; the default city centre is never used as "my position".
  Future<void> _addMeAsPoint() async {
    if (!_meLocated) {
      await _locateMe();
      if (!mounted) return;
      if (!_meLocated) {
        final saved = ref.read(appControllerProvider).me.pos;
        if (saved != kCityCenter) {
          _meLocated = true;
        } else {
          return;
        }
      }
    }
    _addPoint(ref.read(appControllerProvider).me.pos);
  }

  void _resetRoad() {
    _roadPoints = null;
    _roadKm = null;
    _roadMin = null;
  }

  void _addPoint(GeoPoint p) {
    setState(() {
      _points.add(p);
      _resetRoad();
    });
  }

  void _undo() {
    if (_points.isEmpty) return;
    setState(() {
      _points.removeLast();
      _resetRoad();
    });
  }

  bool _samePoints(List<GeoPoint> a, List<GeoPoint> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i].lat != b[i].lat || a[i].lng != b[i].lng) return false;
    }
    return true;
  }

  Future<bool> _routeByRoads() async {
    if (_points.length < 2 || _routingBusy) return _roadPoints != null;
    final snapshot = List<GeoPoint>.from(_points);
    setState(() => _routingBusy = true);
    final res = await ref.read(routingServiceProvider).route(snapshot);
    if (!mounted) return false;
    setState(() {
      _routingBusy = false;
      if (res != null && _samePoints(snapshot, _points)) {
        _roadPoints = res.points;
        _roadKm = res.distanceKm;
        _roadMin = res.durationMin;
      }
    });
    if (res == null) {
      showSnack(
        context,
        tr('OSRM недоступен: показана схема по прямой. Попробуйте позже.'),
      );
      return false;
    }
    return true;
  }

  Future<void> _save() async {
    if (_points.length < 2) {
      showSnack(context, tr('Поставьте минимум две точки на карте'));
      return;
    }
    var onRoads = _roadPoints != null;
    if (!onRoads) {
      onRoads = await _routeByRoads();
      if (!mounted) return;
    }
    if (_points.length < 2) return;
    if (polylineKm(_points) < 0.5) {
      showSnack(
        context,
        tr('Точки слишком близко друг к другу — растяните маршрут'),
      );
      return;
    }
    final points = onRoads && _roadPoints != null
        ? List<GeoPoint>.from(_roadPoints!)
        : List<GeoPoint>.from(_points);
    final route = ref
        .read(appControllerProvider.notifier)
        .createRoute(
          title: _title.text,
          description: _description.text,
          difficulty: _difficulty,
          points: points,
          tags: _tags.toList(),
          coverAsset: photoAsset(_coverIndex),
          distanceKm: onRoads ? _roadKm : null,
          durationMin: onRoads ? _roadMin : null,
        );
    showSnack(
      context,
      onRoads
          ? tr('Маршрут по дорогам OSRM создан · +20 XP')
          : tr('Маршрут создан по прямой (OSRM недоступен) · +20 XP'),
    );
    context.pushReplacement('/route/${route.id}');
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(appControllerProvider);
    final roadKm = _roadPoints != null ? _roadKm : null;
    final roadMin = _roadPoints != null ? _roadMin : null;
    final km = roadKm ?? polylineKm(_points);
    final minutes = roadMin ?? (km <= 0 ? 0 : (km / 42 * 60).round());

    final markers = <RideMarker>[
      for (var i = 0; i < _points.length; i++)
        RideMarker(
          id: 'wp$i',
          position: _points[i],
          anchor: const Offset(-0.5, -1.0),
          child: MapPin(
            icon: i == 0
                ? Icons.trip_origin_rounded
                : (i == _points.length - 1 ? Icons.flag_rounded : Icons.circle),
            color: i == 0 ? AppColors.green : AppColors.orange,
            size: i == 0 || i == _points.length - 1 ? 36 : 22,
            selected: true,
          ),
        ),
    ];

    return AppPage(
      title: tr('Свой маршрут'),
      subtitle: tr('Нажимайте на карту, чтобы ставить точки'),
      actions: [
        RoundIconButton(
          icon: Icons.my_location_rounded,
          onTap: _locateMe,
          color: _meLocated ? AppColors.green : AppColors.text,
        ),
        RoundIconButton(
          icon: Icons.undo_rounded,
          onTap: _points.isEmpty ? null : _undo,
          color: _points.isEmpty ? AppColors.textFaint : AppColors.text,
        ),
        RoundIconButton(
          icon: Icons.delete_sweep_outlined,
          onTap: _points.isEmpty
              ? null
              : () => setState(() {
                  _points.clear();
                  _resetRoad();
                }),
          color: _points.isEmpty ? AppColors.textFaint : AppColors.danger,
        ),
      ],
      bottom: Container(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0E1015),
          border: const Border(top: BorderSide(color: AppColors.stroke)),
        ),
        child: SafeArea(
          top: false,
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _points.isEmpty
                          ? tr('Точек пока нет')
                          : '${formatKm(km)} · ~${formatMinutes(minutes)} · ${_points.length} ${plural(_points.length, tr('точка'), tr('точки'), tr('точек'))}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.body(
                        13,
                        weight: FontWeight.w800,
                        color: _points.isEmpty
                            ? AppColors.textDim
                            : AppColors.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _roadPoints != null
                          ? tr('Маршрут по дорогам OSRM')
                          : tr('Схема по прямой · темп 42 км/ч'),
                      style: AppText.body(
                        11.5,
                        color: _roadPoints != null
                            ? AppColors.green
                            : AppColors.textDim,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              PrimaryButton(
                label: tr('Сохранить'),
                icon: Icons.check_rounded,
                expand: false,
                height: 48,
                onPressed: _points.length >= 2 ? _save : null,
              ),
            ],
          ),
        ),
      ),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(26),
            child: Container(
              height: 330,
              decoration: BoxDecoration(
                color: AppColors.card,
                border: Border.all(color: AppColors.stroke),
                borderRadius: BorderRadius.circular(26),
              ),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RideMap(
                      markers: markers,
                      polylines: [
                        if ((_roadPoints ?? _points).length >= 2)
                          RidePolyline(
                            points: List<GeoPoint>.from(_roadPoints ?? _points),
                            color: AppColors.orange,
                            width: 7,
                          ),
                      ],
                      // Show the dot only after a real fix, never on the
                      // default city centre.
                      userPos: _meLocated ? state.me.pos : null,
                      focus: _focusPos ?? (_meLocated ? state.me.pos : null),
                      focusNonce: _focusNonce,
                      focusZoom: 14.5,
                      bounds: _points.length >= 2
                          ? GeoBounds.fromPoints(
                              _roadPoints ?? _points,
                              pad: 0.25,
                            )
                          : null,
                      fitAll: _points.length >= 2,
                      fitPadding: const EdgeInsets.fromLTRB(28, 48, 28, 62),
                      onTapGeo: _addPoint,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: StatusPill(
                      tr('Нажмите на карту — точка {0}', [_points.length + 1]),
                      color: AppColors.orange,
                      icon: Icons.touch_app_rounded,
                    ),
                  ),
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: 12,
                    child: Row(
                      children: [
                        Expanded(
                          child: _MapAction(
                            label: tr('Старт от меня'),
                            icon: Icons.my_location_rounded,
                            onTap: _addMeAsPoint,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _MapAction(
                            label: tr('Замкнуть круг'),
                            icon: Icons.loop_rounded,
                            onTap: _points.length >= 2
                                ? () => _addPoint(_points.first)
                                : null,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: GhostButton(
              label: _routingBusy
                  ? tr('Прокладываем по дорогам…')
                  : _roadPoints != null
                  ? tr('Маршрут проложен по дорогам OSRM')
                  : tr('Проложить по дорогам (OSRM)'),
              icon: Icons.alt_route_rounded,
              onPressed: _points.length >= 2 && !_routingBusy
                  ? _routeByRoads
                  : null,
            ),
          ),
          if (_points.length < 2)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: InfoBanner(
                icon: Icons.touch_app_rounded,
                color: AppColors.purple,
                title: tr('Как построить маршрут'),
                text: tr(
                  'Поставьте на карте минимум две точки — старт и финиш. Промежуточные точки добавят изгибов, а кнопка «Замкнуть круг» вернёт маршрут к старту. Кнопка «Проложить по дорогам» строит трек по реальным дорогам через OSRM; без сети маршрут сохранится по прямой.',
                ),
              ),
            ),
          FieldLabel(tr('Название маршрута')),
          TextField(
            controller: _title,
            maxLength: 48,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: tr('Например: Вечернее кольцо по набережной'),
            ),
          ),
          FieldLabel(tr('Сложность')),
          SegmentedTabs(
            labels: [
              difficultyLabel('easy'),
              difficultyLabel('medium'),
              difficultyLabel('hard'),
            ],
            index: _difficulties.indexOf(_difficulty),
            onChanged: (i) => setState(() => _difficulty = _difficulties[i]),
          ),
          FieldLabel(tr('Теги'), hint: tr('что важно знать о маршруте')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final t in _tagSuggestions)
                TagPill(
                  t,
                  icon: _tags.contains(t) ? Icons.check_rounded : null,
                  color: AppColors.purple,
                  filled: _tags.contains(t),
                  onTap: () => setState(
                    () => _tags.contains(t) ? _tags.remove(t) : _tags.add(t),
                  ),
                ),
            ],
          ),
          FieldLabel(tr('Обложка')),
          SizedBox(
            height: 64,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 12,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final idx = i + 1;
                final selected = idx == _coverIndex;
                return GestureDetector(
                  onTap: () => setState(() => _coverIndex = idx),
                  child: Container(
                    width: 88,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: selected ? AppColors.orange : AppColors.stroke,
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: CoverImage(asset: photoAsset(idx)),
                  ),
                );
              },
            ),
          ),
          FieldLabel(tr('Описание')),
          TextField(
            controller: _description,
            maxLines: 3,
            maxLength: 300,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              hintText: tr(
                'Покрытие, трафик, где остановиться, для кого подходит',
              ),
            ),
          ),
          const SizedBox(height: 8),
          InfoBanner(
            icon: Icons.safety_check_rounded,
            color: AppColors.green,
            title: tr('Безопасность'),
            text: tr(
              'Не указывайте скорость как цель маршрута и не призывайте к опасному вождению. Расчётное время — ориентир для спокойного темпа, а не норматив.',
            ),
          ),
        ],
      ),
    );
  }
}

class _MapAction extends StatelessWidget {
  const _MapAction({
    required this.label,
    required this.icon,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Opacity(
        opacity: enabled ? 1 : 0.45,
        child: Container(
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.58),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppText.body(
                    12,
                    weight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
