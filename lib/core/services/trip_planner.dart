import 'dart:math' as math;

import '../../data/models.dart';
import '../utils/format.dart';
import '../utils/geo.dart';

import '../l10n/l10n.dart';
/// Offline rule-based trip planner ("TWIND Помощник").
/// It does not call any AI service: routes and places are combined with
/// transparent rules, and the UI clearly labels this as an offline planner.
class PlannerInput {
  const PlannerInput({
    required this.days,
    required this.kmPerDay,
    required this.style,
    required this.pace,
    required this.interests,
  });

  final int days;
  final double kmPerDay;

  /// twisty | scenic | city | highway
  final String style;

  /// calm | active
  final String pace;
  final Set<String> interests; // cafe, nature, photo, fuel
}

class PlannerDay {
  const PlannerDay({
    required this.day,
    required this.title,
    required this.routeTitle,
    required this.km,
    required this.minutes,
    required this.places,
    required this.tip,
    required this.points,
  });

  final int day;
  final String title;
  final String routeTitle;
  final double km;
  final int minutes;
  final List<Place> places;
  final String tip;
  final List<GeoPoint> points;
}

class PlannerResult {
  const PlannerResult({
    required this.days,
    required this.totalKm,
    required this.totalMinutes,
    required this.summary,
    required this.styleLabel,
  });

  final List<PlannerDay> days;
  final double totalKm;
  final int totalMinutes;
  final String summary;
  final String styleLabel;
}

Map<String, String> get plannerStyleLabels => {
  'twisty': tr('Извилистые дороги'),
  'scenic': tr('Панорамы и природа'),
  'city': tr('Город и набережные'),
  'highway': tr('Дальние трассы'),
};

int _seedOf(String s) =>
    s.codeUnits.fold<int>(7, (a, b) => (a * 31 + b) & 0x7fffffff);

PlannerResult buildTripPlan({
  required PlannerInput input,
  required List<RoutePlan> routes,
  required List<Place> places,
  required GeoPoint start,
  DateTime? now,
}) {
  final n = input.days.clamp(1, 7);
  final target = input.kmPerDay.clamp(100.0, 450.0);

  List<String> styleTags;
  String styleLabel;
  double wiggle;
  switch (input.style) {
    case 'twisty':
      styleTags = [tr('повороты'), tr('серпантин')];
      styleLabel = plannerStyleLabels['twisty']!;
      wiggle = 0.62;
      break;
    case 'scenic':
      styleTags = [tr('природа'), tr('рассвет'), tr('озеро')];
      styleLabel = plannerStyleLabels['scenic']!;
      wiggle = 0.42;
      break;
    case 'city':
      styleTags = [tr('город'), tr('ночь')];
      styleLabel = plannerStyleLabels['city']!;
      wiggle = 0.28;
      break;
    default:
      styleTags = [tr('дальняк'), tr('кольцо'), tr('трасса')];
      styleLabel = plannerStyleLabels['highway']!;
      wiggle = 0.2;
  }

  int styleScore(RoutePlan r) {
    var score = 0;
    for (final t in r.tags) {
      if (styleTags.any((s) => t.toLowerCase().contains(s))) score += 3;
    }
    if (r.difficulty == 'hard' && input.style == 'twisty') score += 1;
    // Prefer base routes whose length is closest to the requested daily budget.
    final diff = (r.distanceKm - target).abs();
    if (diff <= 35) score += 2;
    return score;
  }

  final pool = List<RoutePlan>.from(routes);
  if (pool.isNotEmpty) {
    pool.sort((a, b) {
      final sa = styleScore(a), sb = styleScore(b);
      if (sa != sb) return sb.compareTo(sa);
      return (a.distanceKm - target).abs().compareTo(
        (b.distanceKm - target).abs(),
      );
    });
  }

  // Interest → place categories.
  final wantedCategories = <String>{};
  if (input.interests.contains('cafe')) wantedCategories.addAll(['cafe']);
  if (input.interests.contains('nature')) {
    wantedCategories.addAll(['nature', 'view']);
  }
  if (input.interests.contains('photo')) {
    wantedCategories.addAll(['photo', 'view', 'road']);
  }
  if (input.interests.contains('fuel')) {
    wantedCategories.addAll(['fuel', 'service']);
  }
  if (wantedCategories.isEmpty) wantedCategories.addAll(['view', 'cafe']);

  final placePool = places
      .where((p) => wantedCategories.contains(p.category))
      .toList();
  final used = <String>{};

  final tipsCalm = [
    tr('Держите спокойный темп и делайте остановку каждые 100–120 км.'),
    tr('Проверьте давление в шинах и уровень масла перед выездом.'),
    tr('Пейте воду и разминайте спину на каждой остановке.'),
  ];
  final tipsActive = [
    tr('Стартуйте пораньше, чтобы застать пустые дороги и мягкий свет.'),
    tr('Заложите 20 минут запаса на фотографии и кофе.'),
    tr('Следите за погодой: при сильном ветре снижайте темп.'),
  ];
  final tips = input.pace == 'active' ? tipsActive : tipsCalm;

  final days = <PlannerDay>[];
  final points = <GeoPoint>[];
  var totalKm = 0.0;
  var totalMin = 0;

  for (var d = 0; d < n; d++) {
    final hasSaved = pool.isNotEmpty;
    final route = hasSaved ? pool[d % pool.length] : null;
    final dayTarget = route != null ? route.distanceKm : target;
    // Each day is a loop that starts and ends at the same hub point, so the
    // combined plan is one continuous track and easy to ride on a day off.
    final dayWiggle = (wiggle + (input.pace == 'active' ? 0.06 : 0))
        .clamp(0.15, 0.8)
        .toDouble();
    final dayPoints = buildLoop(
      start,
      dayTarget,
      seed: route != null ? _seedOf(route.id) + d * 97 + 13 : _seedOf('plan_$d') + 13,
      wiggle: dayWiggle,
      points: 22,
    );
    final km = polylineKm(dayPoints);
    final minutes = math.max(10, (km / 42 * 60).round());
    final dayPlaces = <Place>[];
    for (final p in placePool) {
      if (dayPlaces.length >= 2) break;
      if (used.contains(p.id) && placePool.length > 2) continue;
      dayPlaces.add(p);
      used.add(p.id);
    }
    points.addAll(dayPoints);
    totalKm += km;
    totalMin += minutes;
    days.add(
      PlannerDay(
        day: d + 1,
        title: tr('День {0}', [d + 1]),
        routeTitle: route?.title ?? tr('Кольцо от вашей точки'),
        km: km,
        minutes: minutes,
        places: dayPlaces,
        tip: tips[d % tips.length],
        points: dayPoints,
      ),
    );
  }

  final summary = tr(
    '{0} в седле: {1} суммарно, около {2} в пути. Стиль: {3}, темп: {4}. Каждый день — кольцо от вашей точки старта: маршрут можно сохранить и открыть в TWIND RIDE.',
    [
      countLabel(n, tr('день'), tr('дня'), tr('дней')),
      formatKm(totalKm),
      formatMinutes(totalMin),
      styleLabel.toLowerCase(),
      input.pace == 'active' ? tr('насыщенный') : tr('спокойный'),
    ],
  );

  return PlannerResult(
    days: days,
    totalKm: totalKm,
    totalMinutes: totalMin,
    summary: summary,
    styleLabel: styleLabel,
  );
}

/// Rebuilds totals and the summary after day tracks were replaced with real
/// road geometry (OSRM).
PlannerResult replacePlannerDays(
  PlannerResult base,
  PlannerInput input,
  List<PlannerDay> days,
) {
  var totalKm = 0.0;
  var totalMin = 0;
  for (final d in days) {
    totalKm += d.km;
    totalMin += d.minutes;
  }
  final summary = tr(
    '{0} в седле: {1} суммарно, около {2} в пути. Стиль: {3}, темп: {4}. Каждый день — кольцо от вашей точки старта: маршрут можно сохранить и открыть в TWIND RIDE.',
    [
      countLabel(days.length, tr('день'), tr('дня'), tr('дней')),
      formatKm(totalKm),
      formatMinutes(totalMin),
      base.styleLabel.toLowerCase(),
      input.pace == 'active' ? tr('насыщенный') : tr('спокойный'),
    ],
  );
  return PlannerResult(
    days: days,
    totalKm: totalKm,
    totalMinutes: totalMin,
    summary: summary,
    styleLabel: base.styleLabel,
  );
}

/// Builds a rough week chart for the stats screen from recorded trips.
List<double> weeklyKm(List<Trip> trips, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final days = <double>[];
  for (var i = 6; i >= 0; i--) {
    final d = DateTime(n.year, n.month, n.day).subtract(Duration(days: i));
    final next = d.add(const Duration(days: 1));
    final km = trips
        .where((t) => !t.startedAt.isBefore(d) && t.startedAt.isBefore(next))
        .fold<double>(0, (a, t) => a + t.distanceKm);
    days.add(km);
  }
  return days;
}

double niceMax(List<double> values) {
  final m = values.isEmpty ? 0.0 : values.reduce(math.max);
  if (m <= 0) return 10;
  final magnitude = math.pow(10, (math.log(m) / math.ln10).floor()).toDouble();
  return ((m / magnitude).ceil() * magnitude).clamp(10.0, 100000.0);
}
