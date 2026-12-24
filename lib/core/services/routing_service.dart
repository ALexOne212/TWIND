import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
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

/// Driving routes from public OSRM-compatible servers (no API key required).
/// The demo server is rate-limited and can be unreachable from some networks,
/// so a second keyless mirror is tried before failing softly to a straight-line
/// estimate instead of blocking the UI.
class RoutingService {
  const RoutingService({this.client});

  /// Optional HTTP client used in tests; production uses [http.get].
  final http.Client? client;

  /// Keyless OSRM-compatible endpoints, tried in order.
  static const List<String> _servers = [
    'https://router.project-osrm.org/route/v1/driving/',
    'https://routing.openstreetmap.de/routed-car/route/v1/driving/',
  ];
  static const Map<String, String> _headers = {
    'User-Agent': PlacesService.userAgent,
    'Accept': 'application/json',
  };
  static const Duration _timeout = Duration(seconds: 8);
  static const int _maxWaypoints = 24;
  static final Map<String, RouteResult> _cache = {};

  /// Builds a road route through [waypoints] in order.
  /// Returns null when every routing server cannot be reached or rejects the
  /// request.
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

    final query = '$coords?overview=full&geometries=geojson&steps=false';
    for (final server in _servers) {
      try {
        final uri = Uri.parse('$server$query');
        final res = client != null
            ? await client!.get(uri, headers: _headers).timeout(_timeout)
            : await http.get(uri, headers: _headers).timeout(_timeout);
        if (res.statusCode != 200) continue;
        final result = _parse(res);
        if (result == null) continue;
        _cache[coords] = result;
        return result;
      } catch (_) {
        // Try the next server.
      }
    }
    return null;
  }

  static RouteResult? _parse(http.Response res) {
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
    return RouteResult(
      points: points,
      distanceKm: distM / 1000,
      durationMin: (durS / 60).round().clamp(1, 100000),
      onRoads: true,
    );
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

/// Overridable in tests so the map can be checked without network access.
final routingServiceProvider = Provider<RoutingService>(
  (ref) => const RoutingService(),
);
