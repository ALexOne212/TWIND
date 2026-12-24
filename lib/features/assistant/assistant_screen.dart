import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/services/routing_service.dart';
import '../../core/services/trip_planner.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/format.dart';
import '../../data/models.dart';
import '../../state/app_controller.dart';
import '../../state/places_controller.dart';
import '../../widgets/common.dart';
import '../../widgets/kit.dart';
import '../../widgets/ride_map.dart';

import '../../core/l10n/l10n.dart';
/// TWIND Помощник — rule-based trip planner on the device.
/// It combines saved routes, real OpenStreetMap places and the rider's
/// preferences, then snaps each day's loop to real roads with OSRM.
class AssistantScreen extends ConsumerStatefulWidget {
  const AssistantScreen({super.key});

  @override
  ConsumerState<AssistantScreen> createState() => _AssistantScreenState();
}

class _AssistantScreenState extends ConsumerState<AssistantScreen> {
  int _days = 2;
  double _kmPerDay = 160;
  String _style = 'scenic';
  String _pace = 'calm';
  final Set<String> _interests = {'cafe', 'photo'};
  PlannerResult? _result;
  String? _savedRouteId;
  final RoutingService _routing = const RoutingService();
  bool _planning = false;
  int _roadsCount = 0;
  int _plannedDays = 0;

  static Map<String, String> get _interestLabels => <String, String>{
    'cafe': tr('Кофейни'),
    'nature': tr('Природа'),
    'photo': tr('Фототочки'),
    'fuel': tr('Заправки'),
  };

  Future<void> _build() async {
    if (_planning) return;
    setState(() => _planning = true);
    final state = ref.read(appControllerProvider);
    await ref.read(placesProvider.notifier).load(state.me.pos);
    if (!mounted) return;
    final fresh = ref.read(appControllerProvider);
    final input = PlannerInput(
      days: _days,
      kmPerDay: _kmPerDay,
      style: _style,
      pace: _pace,
      interests: _interests,
    );
    var result = buildTripPlan(
      input: input,
      routes: fresh.routes,
      places: fresh.places,
      start: fresh.me.pos,
    );
    final snapped = <PlannerDay>[];
    var routed = 0;
    for (final d in result.days) {
      final r = await _routing.route(d.points);
      if (!mounted) return;
      if (r != null && r.onRoads) {
        routed++;
        snapped.add(
          PlannerDay(
            day: d.day,
            title: d.title,
            routeTitle: d.routeTitle,
            km: r.distanceKm,
            minutes: r.durationMin,
            places: d.places,
            tip: d.tip,
            points: r.points,
          ),
        );
      } else {
        snapped.add(d);
      }
    }
    if (!mounted) return;
    if (routed > 0) result = replacePlannerDays(result, input, snapped);
    setState(() {
      _planning = false;
      _result = result;
      _roadsCount = routed;
      _plannedDays = result.days.length;
      _savedRouteId = null;
    });
  }

  void _savePlan() {
    final result = _result;
    if (result == null) return;
    final points = <GeoPoint>[];
    for (final d in result.days) {
      points.addAll(d.points);
    }
    if (points.length < 2) {
      showSnack(context, tr('В плане нет трека для сохранения'));
      return;
    }
    final controller = ref.read(appControllerProvider.notifier);
    final route = controller.createRoute(
      title:
          tr('План на {0}: {1}', [countLabel(result.days.length, tr('день'), tr('дня'), tr('дней')), result.styleLabel]),
      description: result.summary,
      difficulty: _style == 'twisty'
          ? 'hard'
          : (_style == 'city' ? 'easy' : 'medium'),
      points: points,
      tags: [tr('План помощника'), result.styleLabel],
      coverAsset: photoAsset(result.days.length + 3),
    );
    setState(() => _savedRouteId = route.id);
    showSnack(context, tr('План сохранён как маршрут · +20 XP'));
  }

  @override
  Widget build(BuildContext context) {
    final result = _result;
    final start = ref.watch(appControllerProvider.select((s) => s.me.pos));
    final roadNote = _plannedDays == 0
        ? ''
        : _roadsCount == _plannedDays
        ? tr('Все треки проложены по дорогам OSRM')
        : _roadsCount == 0
        ? tr('OSRM недоступен: треки показаны схематично по прямой')
        : tr('По дорогам OSRM: {0} из {1} дней, остальные — схема по прямой', [
            _roadsCount,
            _plannedDays,
          ]);
    return AppPage(
      title: 'TWIND AI',
      subtitle: tr('Помощник · план поездки'),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
           InfoBanner(
            icon: Icons.memory_rounded,
            color: AppColors.purple,
            title: tr('Помощник по правилам'),
            text: tr('Помощник строит план прямо на устройстве по понятным правилам, без ИИ-сервиса и без ключей. Точки интереса берутся из OpenStreetMap, а треки дней прокладываются по дорогам через OSRM. Погоду, пробки и ремонты он не знает — проверьте их перед выездом.'),
          ),
           FieldLabel(tr('Сколько дней')),
          _OptionRow<int>(
            values: const [1, 2, 3, 4, 5],
            selected: _days,
            label: (d) => countLabel(d, tr('день'), tr('дня'), tr('дней')),
            onSelected: (d) => setState(() => _days = d),
          ),
          FieldLabel(tr('Километров в день'), hint: tr('{0} км', [_kmPerDay.round()])),
          Slider(
            value: _kmPerDay,
            min: 100,
            max: 400,
            divisions: 15,
            label: tr('{0} км', [_kmPerDay.round()]),
            onChanged: (v) => setState(() => _kmPerDay = v),
          ),
          Row(
            children: [
              Text(
                tr('100 км'),
                style: AppText.mono(11, color: AppColors.textFaint),
              ),
              const Spacer(),
              Text(
                tr('400 км'),
                style: AppText.mono(11, color: AppColors.textFaint),
              ),
            ],
          ),
           FieldLabel(tr('Стиль поездки')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in plannerStyleLabels.entries)
                TagPill(
                  e.value,
                  color: AppColors.purple,
                  icon: _styleIcon(e.key),
                  filled: _style == e.key,
                  onTap: () => setState(() => _style = e.key),
                ),
            ],
          ),
           FieldLabel(tr('Темп')),
          SegmentedTabs(
            labels: [tr('Спокойный'), tr('Насыщенный')],
            index: _pace == 'calm' ? 0 : 1,
            onChanged: (i) =>
                setState(() => _pace = i == 0 ? 'calm' : 'active'),
          ),
           FieldLabel(tr('Что важно по пути'), hint: tr('можно несколько')),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final e in _interestLabels.entries)
                TagPill(
                  e.value,
                  icon: _interests.contains(e.key) ? Icons.check_rounded : null,
                  color: AppColors.orange,
                  filled: _interests.contains(e.key),
                  onTap: () => setState(() {
                    if (_interests.contains(e.key)) {
                      _interests.remove(e.key);
                    } else {
                      _interests.add(e.key);
                    }
                  }),
                ),
            ],
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: _planning
                ? tr('Составляем план…')
                : tr('Составить план'),
            icon: Icons.auto_awesome_rounded,
            onPressed: _planning ? null : _build,
          ),
          if (result != null && result.days.isNotEmpty) ...[
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(26),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFF1F1A2E), Color(0xFF17191F)],
                ),
                border: Border.all(
                  color: AppColors.purple.withValues(alpha: 0.35),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const IconOrb(
                        icon: Icons.route_rounded,
                        color: AppColors.purple,
                        size: 42,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              tr('План готов'),
                              style: AppText.display(
                                17,
                                weight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${countLabel(result.days.length, tr('день'), tr('дня'), tr('дней'))} · ${formatKm(result.totalKm)} · ~${formatMinutes(result.totalMinutes)}',
                              style: AppText.body(
                                12.5,
                                color: AppColors.textDim,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    result.summary,
                    style: AppText.body(
                      13.5,
                      color: AppColors.text.withValues(alpha: 0.9),
                      height: 1.5,
                    ),
                  ),
                  if (roadNote.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.alt_route_rounded,
                          size: 15,
                          color: _roadsCount > 0
                              ? AppColors.green
                              : AppColors.orange,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            roadNote,
                            style: AppText.body(
                              12,
                              color: AppColors.textDim,
                              weight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            for (final d in result.days)
              _DayPlanCard(day: d, kmPerDay: _kmPerDay),
            if (_savedRouteId != null) ...[
              const SizedBox(height: 4),
              PrimaryButton(
                label: tr('Открыть сохранённый маршрут'),
                icon: Icons.map_rounded,
                gradient: AppColors.greenGradient,
                textColor: AppColors.bg,
                onPressed: () => context.push('/route/$_savedRouteId'),
              ),
            ] else
              PrimaryButton(
                label: tr('Сохранить план как маршрут · +20 XP'),
                icon: Icons.bookmark_add_outlined,
                gradient: AppColors.purpleGradient,
                onPressed: _savePlan,
              ),
            const SizedBox(height: 10),
            Text(
              tr('Каждый день — кольцо от вашей текущей точки. Сохранённый план появится в «Маршрутах» как один общий трек и станет доступен для TWIND RIDE.'),
              textAlign: TextAlign.center,
              style: AppText.body(
                11.5,
                color: AppColors.textFaint,
                height: 1.4,
              ),
            ),
          ],
          if (result == null) ...[
            const SizedBox(height: 16),
            _PreviewHint(start: start),
          ],
        ],
      ),
    );
  }

  IconData _styleIcon(String id) {
    switch (id) {
      case 'twisty':
        return Icons.turn_sharp_right_rounded;
      case 'scenic':
        return Icons.landscape_rounded;
      case 'city':
        return Icons.location_city_rounded;
      default:
        return Icons.add_road_rounded;
    }
  }
}

class _OptionRow<T> extends StatelessWidget {
  const _OptionRow({
    required this.values,
    required this.selected,
    required this.label,
    required this.onSelected,
  });
  final List<T> values;
  final T selected;
  final String Function(T) label;
  final ValueChanged<T> onSelected;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: values.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, i) {
          final v = values[i];
          final active = v == selected;
          return GestureDetector(
            onTap: () => onSelected(v),
            behavior: HitTestBehavior.opaque,
            child: Container(
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: active
                    ? AppColors.purple.withValues(alpha: 0.2)
                    : AppColors.card,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: active
                      ? AppColors.purple.withValues(alpha: 0.65)
                      : AppColors.stroke,
                ),
              ),
              child: Text(
                label(v),
                style: AppText.body(
                  13,
                  weight: FontWeight.w800,
                  color: active ? AppColors.purple : AppColors.text,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DayPlanCard extends StatelessWidget {
  const _DayPlanCard({required this.day, required this.kmPerDay});
  final PlannerDay day;
  final double kmPerDay;

  @override
  Widget build(BuildContext context) {
    final pts = day.points;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: AppColors.stroke),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 168,
            child: Stack(
              fit: StackFit.expand,
              children: [
                RideMap(
                  bounds: GeoBounds.fromPoints(pts, pad: 0.2),
                  fitAll: true,
                  interactive: false,
                  polylines: [
                    RidePolyline(
                      points: pts,
                      color: AppColors.purple,
                      width: 7,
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
                          size: 36,
                          selected: true,
                        ),
                      ),
                  ],
                ),
                Positioned(
                  left: 10,
                  top: 10,
                  child: StatusPill(
                    day.title,
                    color: AppColors.purple,
                    icon: Icons.calendar_today_rounded,
                  ),
                ),
                Positioned(
                  left: 10,
                  right: 10,
                  bottom: 10,
                  child: Row(
                    children: [
                      StatusPill(
                        formatKm(day.km),
                        color: AppColors.orange,
                        icon: Icons.route_rounded,
                      ),
                      const SizedBox(width: 6),
                      StatusPill(
                        '~${formatMinutes(day.minutes)}',
                        color: AppColors.info,
                        icon: Icons.schedule_rounded,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Основа: {0}', [day.routeTitle]),
                  style: AppText.body(14.5, weight: FontWeight.w800),
                ),
                const SizedBox(height: 8),
                if (day.places.isEmpty)
                  Text(
                    tr('Остановки не подобраны — выберите больше интересов.'),
                    style: AppText.body(
                      12.5,
                      color: AppColors.textDim,
                      height: 1.4,
                    ),
                  )
                else
                  for (final p in day.places)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.place_rounded,
                            size: 15,
                            color: AppColors.orange,
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              '${p.name} · ${categoryLabel(p.category)}${p.address.isEmpty ? '' : ' · ${p.address}'}',
                              style: AppText.body(
                                12.5,
                                color: AppColors.text.withValues(alpha: 0.88),
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                const SizedBox(height: 6),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.tips_and_updates_outlined,
                      size: 16,
                      color: AppColors.green,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        day.tip,
                        style: AppText.body(
                          12.5,
                          color: AppColors.textDim,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewHint extends StatelessWidget {
  const _PreviewHint({required this.start});
  final GeoPoint start;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Column(
        children: [
          const IconOrb(
            icon: Icons.explore_outlined,
            color: AppColors.purple,
            size: 52,
          ),
          const SizedBox(height: 12),
          Text(
            tr('Куда поедем?'),
            style: AppText.display(16, weight: FontWeight.w700),
          ),
          const SizedBox(height: 6),
          Text(
            tr('Выберите количество дней, комфортный километраж и стиль — помощник соберёт кольцевые маршруты от вашей точки ({0}, {1}) с остановками в интересных местах и сохранит план как маршрут.', [start.lat.toStringAsFixed(2), start.lng.toStringAsFixed(2)]),
            textAlign: TextAlign.center,
            style: AppText.body(13, color: AppColors.textDim, height: 1.45),
          ),
        ],
      ),
    );
  }
}
