import 'package:flutter_test/flutter_test.dart';
import 'package:rideon/core/l10n/l10n.dart';
import 'package:rideon/core/services/privacy.dart';
import 'package:rideon/core/services/route_generator.dart';
import 'package:rideon/core/utils/gamification.dart';
import 'package:rideon/core/utils/geo.dart';
import 'package:rideon/data/defaults.dart';
import 'package:rideon/data/models.dart';

void main() {
  test('appearance settings round trip and clamp invalid values', () {
    final settings = Settings(glowColor: 'blue', glowStrength: 0.8, glassOpacity: 0.7, reduceEffects: true, backgroundTone: 'graphite');
    final restored = Settings.fromJson(settings.toJson());
    expect(restored.glowColor, 'blue');
    expect(restored.glowStrength, 0.8);
    expect(restored.glassOpacity, 0.7);
    expect(restored.reduceEffects, isTrue);
    expect(restored.backgroundTone, 'graphite');
    final invalid = Settings.fromJson({'glowColor': 'unknown', 'glowStrength': 8, 'glassOpacity': 0.1});
    expect(invalid.glowColor, 'orange');
    expect(invalid.glowStrength, 1);
    expect(invalid.glassOpacity, 0.65);
  });
  group('geo', () {
    test('haversine is zero for identical points', () {
      expect(haversineKm(kCityCenter, kCityCenter), 0);
    });

    test('one degree of latitude is about 111 km', () {
      final d = haversineKm(
        const GeoPoint(55.0, 37.0),
        const GeoPoint(56.0, 37.0),
      );
      expect(d, greaterThan(110.5));
      expect(d, lessThan(112.0));
    });

    test('polylineKm sums consecutive segments', () {
      final pts = [
        const GeoPoint(55.0, 37.0),
        const GeoPoint(55.0, 37.0),
        const GeoPoint(55.01, 37.0),
      ];
      expect(polylineKm(pts), closeTo(haversineKm(pts[1], pts[2]), 1e-9));
      expect(polylineKm(const [GeoPoint(55, 37)]), 0);
    });

    test('pointAlong returns start, middle and end of a segment', () {
      const a = GeoPoint(55.0, 37.0);
      const b = GeoPoint(55.0, 38.0);
      final pts = [a, b];
      expect(pointAlong(pts, 0).lat, a.lat);
      expect(pointAlong(pts, 1).lng, b.lng);
      final mid = pointAlong(pts, 0.5);
      expect(mid.lat, closeTo(55.0, 1e-9));
      expect(mid.lng, closeTo(37.5, 0.01));
    });

    test('offsetPoint moves north and east as requested', () {
      final p = offsetPoint(kCityCenter, 1.11, 1.0);
      expect(haversineKm(kCityCenter, p), greaterThan(0.9));
      expect(p.lat, greaterThan(kCityCenter.lat));
      expect(p.lng, greaterThan(kCityCenter.lng));
    });

    test('isWithin checks radius in metres', () {
      const p = GeoPoint(55.751244, 37.618423);
      expect(isWithin(p, p, 1), isTrue);
      expect(isWithin(offsetPoint(p, 1.0, 0), p, 500), isFalse);
    });
  });

  group('route generator', () {
    test('buildLoop closes the loop and matches the requested length', () {
      final pts = buildLoop(kCityCenter, 30, seed: 3, wiggle: 0.5, points: 24);
      expect(pts.length, 25);
      expect(pts.first.lat, pts.last.lat);
      expect(pts.first.lng, pts.last.lng);
      final km = polylineKm(pts);
      expect(km, closeTo(30, 3));
    });

    test('buildLoop grows with the target length', () {
      final short = polylineKm(buildLoop(kCityCenter, 20, seed: 5));
      final long = polylineKm(buildLoop(kCityCenter, 120, seed: 5));
      expect(long, greaterThan(short * 3));
    });

    test('generateSurpriseRoute is deterministic for a seed', () {
      final a = generateSurpriseRoute(
        styleId: 'twisty',
        targetKm: 45,
        seed: 11,
        start: kCityCenter,
      );
      final b = generateSurpriseRoute(
        styleId: 'twisty',
        targetKm: 45,
        seed: 11,
        start: kCityCenter,
      );
      expect(a.title, b.title);
      expect(a.points.length, b.points.length);
      expect(a.distanceKm, b.distanceKm);
      expect(a.durationMin, greaterThanOrEqualTo(15));
      expect(a.points.first.lat, closeTo(kCityCenter.lat, 10));
      expect(a.description, contains('Удиви меня'));
    });

    test('generateSurpriseRoute clamps the requested distance', () {
      final tiny = generateSurpriseRoute(
        styleId: 'city',
        targetKm: 1,
        seed: 2,
        start: kCityCenter,
      );
      // 15 km minimum target.
      expect(tiny.distanceKm, greaterThan(10));
      expect(SurpriseStyle.byId('unknown').id, 'twisty');
      expect(SurpriseStyle.all.length, 4);
    });
  });

  group('gamification', () {
    test('level thresholds', () {
      final l1 = levelInfo(0);
      expect(l1.level, 1);
      expect(l1.inLevel, 0);
      expect(l1.forNext, 250);
      expect(l1.progress, 0);

      final l1max = levelInfo(249);
      expect(l1max.level, 1);
      expect(l1max.inLevel, 249);

      final l2 = levelInfo(250);
      expect(l2.level, 2);
      expect(l2.inLevel, 0);
      expect(l2.forNext, 350);

      final l3 = levelInfo(600);
      expect(l3.level, 3);
      expect(l3.inLevel, 0);

      expect(levelForXp(-50), 1);
      expect(levelForXp(1250), 4);
      final li = levelInfo(1250);
      expect(li.level, 4);
      expect(li.inLevel, 200);
      expect(li.progress, closeTo(200 / 550, 1e-9));
    });

    test('xp rewards are positive and never speed based', () {
      const values = [
        Xp.post,
        Xp.comment,
        Xp.routeCreate,
        Xp.meetJoin,
        Xp.meetCreate,
        Xp.tripReal,
        Xp.bikeAdd,
        Xp.maintenanceDone,
        Xp.clubJoin,
        Xp.helpCreate,
        Xp.helpRespond,
        Xp.chatMessage,
      ];
      for (final v in values) {
        expect(v, greaterThan(0));
      }
    });
  });

  group('privacy rules', () {
    const home = GeoPoint(55.751244, 37.618423);

    test('home hiding radius works in metres', () {
      final settings = Settings(home: home, hideHomeRadiusM: 1000);
      expect(isHiddenByHome(settings, home), isTrue);
      expect(isHiddenByHome(settings, offsetPoint(home, 0.5, 0)), isTrue);
      expect(isHiddenByHome(settings, offsetPoint(home, 2.0, 0)), isFalse);
      expect(isHiddenByHome(Settings(), home), isFalse);
    });

    test(
      'nearby riders exclude me, stay sorted by distance and respect home',
      () {
        final state = buildInitialState();
        state.riders.addAll([
          Rider(
            id: 'r_far',
            name: 'Далеко',
            username: 'far',
            pos: offsetPoint(kCityCenter, 4, 0),
          ),
          Rider(
            id: 'r_near',
            name: 'Рядом',
            username: 'near',
            pos: offsetPoint(kCityCenter, 0.5, 0),
          ),
          Rider(
            id: 'r_mid',
            name: 'Средне',
            username: 'mid',
            pos: offsetPoint(kCityCenter, 2, 0),
          ),
        ]);
        expect(nearbyRiders(state).any((r) => r.isMe), isFalse);
        expect(nearbyRiders(state).length, 3);
        expect(nearbyRiders(state).first.id, 'r_near');

        final dists = [
          for (final r in nearbyRiders(state)) haversineKm(state.me.pos, r.pos),
        ];
        final sorted = List<double>.from(dists)..sort();
        for (var i = 0; i < dists.length; i++) {
          expect(dists[i], closeTo(sorted[i], 1e-9));
        }

        // Put the home point exactly on a rider with a 1 km hiding radius.
        final target = state.riders.firstWhere((r) => r.id == 'r_near');
        state.settings.home = target.pos;
        state.settings.hideHomeRadiusM = 1000;
        expect(nearbyRiders(state).any((r) => r.id == 'r_near'), isFalse);
        expect(nearbyRiders(state).length, 2);

        state.settings.nearbyEnabled = false;
        expect(nearbyRiders(state), isEmpty);
      },
    );

    test('coarseArea never exposes more than one decimal digit', () {
      final masked = coarseArea(const GeoPoint(55.751244, 37.618423));
      expect(masked, '55.8••, 37.6••');
      expect(masked.contains('55.751'), isFalse);
    });

    test('masked home keeps only one decimal digit', () {
      final s = buildInitialState();
      s.settings.home = const GeoPoint(55.761234, 37.601234);
      final masked = coarseArea(s.settings.home!);
      expect(masked, '55.8••, 37.6••');
      expect(masked.contains('55.761234'), isFalse);
    });
  });

  group('localization', () {
    tearDown(() => setL10nLanguage('ru'));

    test('Russian is the default and English comes from the dictionary', () {
      setL10nLanguage('ru');
      expect(isEnglish, isFalse);
      expect(tr('Настройки'), 'Настройки');

      setL10nLanguage('en');
      expect(isEnglish, isTrue);
      expect(tr('Настройки'), 'Settings');
      expect(
        tr('OpenStreetMap · онлайн · мест: {0}', [7]),
        'OpenStreetMap · online · places: 7',
      );
      // Missing keys fall back to the Russian source string.
      expect(tr('Строка без перевода'), 'Строка без перевода');
    });
  });

  test('random generator stays in [0, 1)', () {
    final rng = Lcg(42);
    for (var i = 0; i < 200; i++) {
      final v = rng.next();
      expect(v, greaterThanOrEqualTo(0));
      expect(v, lessThan(1));
      expect(v.isNaN, isFalse);
    }
  });
}
