import 'dart:math' as math;

import '../../data/models.dart';

/// Fallback map centre used until the device's own GPS position is known.
const GeoPoint kCityCenter = GeoPoint(55.751244, 37.618423);

/// Default viewport around the fallback centre. Positions received from GPS
/// outside this box are still displayed by the map widget.
const double kMinLat = 55.60;
const double kMaxLat = 55.90;
const double kMinLng = 37.36;
const double kMaxLng = 37.92;

double haversineKm(GeoPoint a, GeoPoint b) {
  const r = 6371.0;
  final dLat = (b.lat - a.lat) * math.pi / 180;
  final dLng = (b.lng - a.lng) * math.pi / 180;
  final la1 = a.lat * math.pi / 180;
  final la2 = b.lat * math.pi / 180;
  final h =
      math.sin(dLat / 2) * math.sin(dLat / 2) +
      math.cos(la1) * math.cos(la2) * math.sin(dLng / 2) * math.sin(dLng / 2);
  return 2 * r * math.asin(math.sqrt(h.clamp(0.0, 1.0)));
}

double polylineKm(List<GeoPoint> pts) {
  var total = 0.0;
  for (var i = 1; i < pts.length; i++) {
    total += haversineKm(pts[i - 1], pts[i]);
  }
  return total;
}

/// Returns a point at [t] (0..1) along a polyline, interpolating linearly.
GeoPoint pointAlong(List<GeoPoint> pts, double t) {
  if (pts.isEmpty) return kCityCenter;
  if (pts.length == 1 || t <= 0) return pts.first;
  if (t >= 1) return pts.last;
  final lengths = <double>[];
  var total = 0.0;
  for (var i = 1; i < pts.length; i++) {
    final d = haversineKm(pts[i - 1], pts[i]);
    lengths.add(d);
    total += d;
  }
  if (total == 0) return pts.first;
  var target = total * t;
  for (var i = 0; i < lengths.length; i++) {
    if (target <= lengths[i]) {
      final f = lengths[i] == 0 ? 0.0 : target / lengths[i];
      return GeoPoint(
        pts[i].lat + (pts[i + 1].lat - pts[i].lat) * f,
        pts[i].lng + (pts[i + 1].lng - pts[i].lng) * f,
      );
    }
    target -= lengths[i];
  }
  return pts.last;
}

/// Deterministic pseudo-random generator for reproducible route loops.
class Lcg {
  Lcg(this.seed);
  int seed;
  double next() {
    seed = (seed * 1103515245 + 12345) & 0x7fffffff;
    return seed / 0x7fffffff;
  }
}

/// Builds a smooth loop route around [center] whose length is close to [targetKm].
List<GeoPoint> buildLoop(
  GeoPoint center,
  double targetKm, {
  int seed = 7,
  double wiggle = 0.45,
  int points = 22,
}) {
  final rng = Lcg(seed);
  final phase1 = rng.next() * math.pi * 2;
  final phase2 = rng.next() * math.pi * 2;
  final phase3 = rng.next() * math.pi * 2;
  final aspect = 0.55 + rng.next() * 0.6;

  List<GeoPoint> ring(double radiusKm) {
    final out = <GeoPoint>[];
    for (var i = 0; i < points; i++) {
      final a = i / points * math.pi * 2;
      final r =
          radiusKm *
          (1 +
              wiggle * 0.35 * math.sin(3 * a + phase1) +
              wiggle * 0.22 * math.sin(5 * a + phase2) +
              wiggle * 0.12 * math.sin(8 * a + phase3));
      final lat = center.lat + (r / 111.0) * math.sin(a) * aspect;
      final lng =
          center.lng +
          (r / (111.0 * math.cos(center.lat * math.pi / 180))) * math.cos(a);
      out.add(GeoPoint(lat, lng));
    }
    out.add(out.first);
    return out;
  }

  // Binary search the radius that yields the requested length.
  var lo = 0.5, hi = 120.0;
  List<GeoPoint> best = ring(lo);
  for (var i = 0; i < 22; i++) {
    final mid = (lo + hi) / 2;
    final pts = ring(mid);
    final km = polylineKm(pts);
    best = pts;
    if (km < targetKm) {
      lo = mid;
    } else {
      hi = mid;
    }
  }
  return best;
}

/// Offsets a base point by a small vector; handy for placing nearby markers.
GeoPoint offsetPoint(GeoPoint p, double northKm, double eastKm) => GeoPoint(
  p.lat + northKm / 111.0,
  p.lng + eastKm / (111.0 * math.cos(p.lat * math.pi / 180)),
);

bool isWithin(GeoPoint point, GeoPoint target, double radiusMeters) =>
    haversineKm(point, target) * 1000 <= radiusMeters;
