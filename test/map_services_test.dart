import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:rideon/core/services/location_service.dart';
import 'package:rideon/core/services/routing_service.dart';
import 'package:rideon/core/utils/geo.dart';
import 'package:rideon/data/models.dart';
import 'package:rideon/widgets/ride_map.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('LocationService', () {
    test(
      'fails soft with a clear reason when the GPS plugin is missing',
      () async {
        final res = await const LocationService().locate();
        expect(res.ok, isFalse);
        expect(res.pos, isNull);
        expect(res.failure, LocationFailure.unavailable);
        // Backwards-compatible helper never throws either.
        expect(await const LocationService().currentPosition(), isNull);
      },
    );

    test('LocationResult carries the position or the failure reason', () {
      const ok = LocationResult.ok(GeoPoint(55.75, 37.61));
      expect(ok.ok, isTrue);
      expect(ok.pos?.lat, 55.75);
      expect(ok.failure, isNull);
      expect(ok.stale, isFalse);

      const failed = LocationResult.failed(LocationFailure.permissionDenied);
      expect(failed.ok, isFalse);
      expect(failed.pos, isNull);
      expect(failed.failure, LocationFailure.permissionDenied);
    });
  });

  group('RoutingService', () {
    test(
      'falls back to the second keyless OSRM server and parses roads',
      () async {
        final requests = <Uri>[];
        final client = MockClient((req) async {
          requests.add(req.url);
          if (req.url.host == 'router.project-osrm.org') {
            return http.Response('unavailable', 503);
          }
          return http.Response(
            jsonEncode({
              'code': 'Ok',
              'routes': [
                {
                  'distance': 12345.0,
                  'duration': 900.0,
                  'geometry': {
                    'type': 'LineString',
                    'coordinates': [
                      [37.60, 55.70],
                      [37.61, 55.71],
                      [37.62, 55.72],
                    ],
                  },
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        });

        final res = await RoutingService(client: client)
            .route(const [GeoPoint(55.70, 37.60), GeoPoint(55.72, 37.62)]);

        expect(res, isNotNull);
        expect(res!.onRoads, isTrue);
        expect(res.distanceKm, closeTo(12.345, 1e-9));
        expect(res.durationMin, 15);
        expect(res.points.length, 3);
        expect(res.points.first.lat, closeTo(55.70, 1e-9));
        expect(res.points.last.lng, closeTo(37.62, 1e-9));
        expect(requests.length, 2);
        expect(requests[0].host, 'router.project-osrm.org');
        expect(requests[1].host, 'routing.openstreetmap.de');
        expect(requests[1].path, contains('/routed-car/route/v1/driving/'));
        expect(requests[1].queryParameters['overview'], 'full');
        expect(requests[1].queryParameters['geometries'], 'geojson');
      },
    );

    test(
      'returns null when every server fails, so the UI can estimate',
      () async {
        final client = MockClient((_) async => http.Response('down', 502));
        final res = await RoutingService(client: client)
            .route(const [GeoPoint(12.111, 34.222), GeoPoint(12.333, 34.444)]);
        expect(res, isNull);

        final estimate = RouteResult.estimate(const [
          GeoPoint(12.111, 34.222),
          GeoPoint(12.333, 34.444),
        ]);
        expect(estimate.onRoads, isFalse);
        expect(estimate.points.length, 2);
        expect(estimate.distanceKm, greaterThan(0));
        expect(estimate.durationMin, greaterThan(0));
      },
    );

    test('rejects malformed OSRM answers instead of drawing garbage', () async {
      final client = MockClient(
        (_) async => http.Response(
          jsonEncode({
            'code': 'Ok',
            'routes': [
              {
                'distance': 500,
                'duration': 60,
                'geometry': {
                  'coordinates': [
                    [37.6, 55.7],
                  ],
                },
              },
            ],
          }),
          200,
        ),
      );
      final res = await RoutingService(client: client)
          .route(const [GeoPoint(15.101, 16.202), GeoPoint(15.303, 16.404)]);
      expect(res, isNull);
    });
  });

  group('Vector map style', () {
    test('uses the dark OpenFreeMap style for the map on phones', () {
      expect(
        openFreeMapStyleUrl(dark: true),
        'https://tiles.openfreemap.org/styles/dark',
      );
      expect(
        openFreeMapStyleUrl(dark: false),
        'https://tiles.openfreemap.org/styles/positron',
      );
    });
  });

  group('Vector marker projection', () {
    const defaultLat = 55.751244;
    const defaultLng = 37.618423;
    const center = GeoPoint(defaultLat, defaultLng);
    const width = 390.0;
    const height = 844.0;

    math.Point<double> project(
      GeoPoint point, {
      double zoom = 15,
      double centerLat = defaultLat,
      double centerLng = defaultLng,
      double bearing = 0,
    }) => projectGeoPointToScreen(
      point: point,
      centerLat: centerLat,
      centerLng: centerLng,
      zoom: zoom,
      width: width,
      height: height,
      bearing: bearing,
    );

    test('puts the camera target at the viewport centre', () {
      final p = project(center);
      expect(p.x, closeTo(width / 2, 1e-9));
      expect(p.y, closeTo(height / 2, 1e-9));
    });

    test('matches MapLibre Web Mercator scale for nearby points', () {
      // Mirror MapLibre Native's project() formula independently.
      const tileWorld = 512.0;
      final worldSize = tileWorld * math.pow(2.0, 15);
      final east = project(const GeoPoint(55.751244, 37.628423));
      expect(
        east.x - width / 2,
        closeTo((0.01 / 360.0) * worldSize, 1e-6),
      );
      expect(east.y, closeTo(height / 2, 1e-6));

      double nativeY(double lat) =>
          (180.0 -
              (math.log(math.tan(math.pi / 4 + lat * math.pi / 360.0)) *
                      180.0 /
                      math.pi)) /
          360.0;
      final north = project(const GeoPoint(55.761244, 37.618423));
      expect(north.x, closeTo(width / 2, 1e-6));
      expect(
        north.y - height / 2,
        closeTo(
          (nativeY(55.761244) - nativeY(55.751244)) * worldSize,
          1e-6,
        ),
      );
      expect(north.y, lessThan(height / 2));
    });

    test('zooming scales offsets and panning shifts them by the map delta', () {
      const point = GeoPoint(55.751244, 37.638423);
      final at15 = project(point, zoom: 15);
      final at16 = project(point, zoom: 16);
      expect(
        at16.x - width / 2,
        closeTo((at15.x - width / 2) * 2, 1e-6),
      );
      expect(
        at16.y - height / 2,
        closeTo((at15.y - height / 2) * 2, 1e-6),
      );

      final panned = project(point, centerLng: defaultLng + 0.01);
      expect(
        panned.x,
        closeTo(at15.x - (0.01 / 360.0) * 512.0 * math.pow(2.0, 15), 1e-6),
      );
    });

    test('rotates screen offsets with bearing and wraps longitudes', () {
      final east = project(const GeoPoint(55.751244, 37.628423));
      final dx = east.x - width / 2;
      final bearing90 = project(
        const GeoPoint(55.751244, 37.628423),
        bearing: 90,
      );
      expect(bearing90.x, closeTo(width / 2, 1e-6));
      expect(bearing90.y, closeTo(height / 2 - dx, 1e-6));

      final acrossDateLine = projectGeoPointToScreen(
        point: const GeoPoint(0, -179.9),
        centerLat: 0,
        centerLng: 179.9,
        zoom: 10,
        width: 300,
        height: 300,
      );
      expect(acrossDateLine.x - 150, closeTo((0.2 / 360.0) * 512 * 1024, 1e-6));
      expect(acrossDateLine.y, closeTo(150, 1e-6));
    });
  });
}
