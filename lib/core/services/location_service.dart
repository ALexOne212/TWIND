import 'dart:async';

import 'package:geolocator/geolocator.dart';

import '../../data/models.dart';

class GpsFix {
  const GpsFix({required this.pos, this.speedKmh = 0});
  final GeoPoint pos;
  final double speedKmh;
}

/// Thin wrapper around geolocator. Every method fails softly (returns null /
/// empty stream) so the app stays fully usable without location permission.
class LocationService {
  const LocationService();

  Future<GeoPoint?> currentPosition({
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return null;
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeLimit,
        ),
      );
      return GeoPoint(pos.latitude, pos.longitude);
    } catch (_) {
      return null;
    }
  }

  /// Stream of GPS fixes with speed. Emits nothing when permission is missing.
  Stream<GpsFix> positionStream() {
    return Geolocator.getPositionStream(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            distanceFilter: 4,
          ),
        )
        .map(
          (p) => GpsFix(
            pos: GeoPoint(p.latitude, p.longitude),
            speedKmh: p.speed.isFinite && p.speed > 0 ? p.speed * 3.6 : 0,
          ),
        )
        .handleError((Object _) {});
  }
}
