import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/models.dart';
import '../utils/geo.dart';
import 'places_service.dart';

/// Result of a routing request.
class RouteResult {
  const RouteResult({
    required this.points,
    required this.distanceKm,
    required this.durationMin,
    required this.onRoads,
  });

  final List<GeoPoint> points;
  final double distanceKm;
  final int durationMin;

  /// True when the geometry follows real roads (OSRM); false for the
  /// straight-line fallback used when the routing server is unreachable.
  final bool onRoads;

  /// Rough estimate at a calm 42 km/h pace.
  static RouteResult estimate(List<GeoPoint> waypoints) {
    final km = polylineKm(waypoints);
    return RouteResult(
      points: waypoints,
      distanceKm: km,
      durationMin: km <= 0 ? 0 : (km / 42 * 60).round(),
      onRoads: false,
    );
  }
}

/// Driving routes from the public OSRM routing server (no API key required).
/// The service is free and rate-limited, so every call fails softly to a
/// straight-line estimate instead of blocking the UI.
class RoutingService {
  const RoutingService();

  static const String _base =
      'https://router.project-osrm.org/route/v1/driving/';
  static const Duration _timeout = Duration(seconds: 16);
  static const int _maxWaypoints = 24;
  static final Map<String, RouteResult> _cache = {};

  /// Builds a road route through [waypoints] in order.
  /// Returns null when OSRM cannot be reached or rejects the request.
  Future<RouteResult?> route(List<GeoPoint> waypoints) async {
    if (waypoints.length < 2) return null;
    final cleaned = <GeoPoint>[];
    for (final p in waypoints) {
      if (cleaned.isEmpty || cleaned.last != p) cleaned.add(p);
    }
    if (cleaned.length < 2) return null;
    final list = cleaned.length > _maxWaypoints
        ? _decimate(cleaned, _maxWaypoints)
        : cleaned;
    final coords = list
        .map((p) => '${p.lng.toStringAsFixed(5)},${p.lat.toStringAsFixed(5)}')
        .join(';');
    final cached = _cache[coords];
    if (cached != null) return cached;
    try {
      final uri = Uri.parse(
        '$_base$coords?overview=full&geometries=geojson&steps=false',
      );
      final res = await http
          .get(
            uri,
            headers: const {
              'User-Agent': PlacesService.userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return null;
      final json = jsonDecode(utf8.decode(res.bodyBytes));
      if (json is! Map || json['code'] != 'Ok') return null;
      final routes = json['routes'];
      if (routes is! List || routes.isEmpty) return null;
      final first = routes.first;
      if (first is! Map) return null;
      final geometry = first['geometry'];
      final coordsRaw = geometry is Map ? geometry['coordinates'] : null;
      if (coordsRaw is! List || coordsRaw.length < 2) return null;
      final points = <GeoPoint>[];
      for (final c in coordsRaw) {
        if (c is List && c.length >= 2) {
          final lng = _num(c[0]), lat = _num(c[1]);
          if (lat != null && lng != null) points.add(GeoPoint(lat, lng));
        }
      }
      if (points.length < 2) return null;
      final distM = _num(first['distance']) ?? 0;
      final durS = _num(first['duration']) ?? 0;
      final result = RouteResult(
        points: points,
        distanceKm: distM / 1000,
        durationMin: (durS / 60).round().clamp(1, 100000),
        onRoads: true,
      );
      _cache[coords] = result;
      return result;
    } catch (_) {
      return null;
    }
  }

  static List<GeoPoint> _decimate(List<GeoPoint> pts, int max) {
    final out = <GeoPoint>[];
    final step = (pts.length - 1) / (max - 1);
    for (var i = 0; i < max; i++) {
      out.add(pts[(i * step).round().clamp(0, pts.length - 1)]);
    }
    out[out.length - 1] = pts.last;
    return out;
  }

  static double? _num(Object? v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }
}
