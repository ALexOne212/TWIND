import 'dart:math' as math;

import '../../data/models.dart';
import '../utils/format.dart';
import '../utils/geo.dart';

import '../l10n/l10n.dart';
/// "Удиви меня" — deterministic generator of a loop route around the rider.
/// Works completely offline: the shape comes from harmonics, the length is
/// matched to [targetKm] with binary search on the loop radius.
class SurpriseStyle {
  const SurpriseStyle(
    this.id,
    this.label,
    this.wiggle,
    this.coverAsset,
    this.difficulty,
    this.tags,
  );
  final String id;
  final String label;
  final double wiggle;
  final String coverAsset;
  final String difficulty;
  final List<String> tags;

  static List<SurpriseStyle> get all => [
    SurpriseStyle(
      'twisty',
      tr('Серпантин'),
      0.66,
      'assets/photos/cover_08.jpg',
      'hard',
      [tr('Повороты'), tr('Генератор')],
    ),
    SurpriseStyle(
      'nature',
      tr('Природа'),
      0.42,
      'assets/photos/cover_02.jpg',
      'medium',
      [tr('Природа'), tr('Генератор')],
    ),
    SurpriseStyle('city', tr('Город'), 0.3, 'assets/photos/cover_10.jpg', 'easy', [
      tr('Город'),
      tr('Генератор'),
    ]),
    SurpriseStyle(
      'highway',
      tr('Трасса'),
      0.2,
      'assets/photos/cover_01.jpg',
      'medium',
      [tr('Трасса'), tr('Генератор')],
    ),
  ];

  static SurpriseStyle byId(String id) =>
      all.firstWhere((s) => s.id == id, orElse: () => all.first);
}

class GeneratedRoute {
  const GeneratedRoute({
    required this.title,
    required this.description,
    required this.style,
    required this.points,
    required this.distanceKm,
    required this.durationMin,
    required this.coverAsset,
  });

  final String title;
  final String description;
  final SurpriseStyle style;
  final List<GeoPoint> points;
  final double distanceKm;
  final int durationMin;
  final String coverAsset;
}

List<String> get _adjectives => [
  tr('Северная'),
  tr('Тихая'),
  tr('Закатная'),
  tr('Рассветная'),
  tr('Дикая'),
  tr('Дальняя'),
  tr('Ночная'),
  tr('Тёплая'),
  tr('Крутая'),
  tr('Звёздная'),
  tr('Лесная'),
  tr('Вольная'),
  tr('Смелая'),
  tr('Медленная'),
  tr('Ясная'),
  tr('Попутная'),
];
List<String> get _nouns => [
  tr('петля'),
  tr('дуга'),
  tr('тропа'),
  tr('подкова'),
  tr('восьмёрка'),
  tr('карусель'),
  tr('спираль'),
  tr('линия'),
];

GeneratedRoute generateSurpriseRoute({
  required String styleId,
  required double targetKm,
  required int seed,
  required GeoPoint start,
}) {
  final style = SurpriseStyle.byId(styleId);
  final rng = Lcg(seed * 7 + 13);
  final km = targetKm.clamp(15.0, 350.0);
  final pts = buildLoop(
    start,
    km,
    seed: seed,
    wiggle: style.wiggle,
    points: 24,
  );
  final realKm = polylineKm(pts);
  final adj =
      _adjectives[(rng.next() * _adjectives.length).floor() %
          _adjectives.length];
  final noun = _nouns[(rng.next() * _nouns.length).floor() % _nouns.length];
  final title = '$adj $noun';
  final minutes = math.max(15, (realKm / 42 * 60).round());
  final description = tr(
    'Маршрут «Удиви меня»: {0}, старт и финиш в одной точке. Протяжённость {1}, ориентировочное время {2}. Перед выездом проверьте покрытие и погоду.',
    [style.label.toLowerCase(), formatKm(realKm), formatMinutes(minutes)],
  );
  return GeneratedRoute(
    title: title,
    description: description,
    style: style,
    points: pts,
    distanceKm: realKm,
    durationMin: minutes,
    coverAsset: style.coverAsset,
  );
}
