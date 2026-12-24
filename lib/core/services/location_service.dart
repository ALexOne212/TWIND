import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';

import '../../data/models.dart';

class GpsFix {
  const GpsFix({
    required this.pos,
    this.speedKmh = 0,
    this.speedAvailable = true,
  });
  final GeoPoint pos;
  final double speedKmh;
  final bool speedAvailable;
}

/// Why a location request did not return coordinates.
enum LocationFailure {
  /// GPS / system location switch is off.
  serviceDisabled,

  /// The user has not granted location access (yet).
  permissionDenied,

  /// Location access is blocked permanently; only app settings can fix it.
  permissionDeniedForever,

  /// Permission is granted but no fix arrived in time.
  timeout,

  /// The plugin is unavailable or returned an unexpected error.
  unavailable,
}

/// Result of a location request: coordinates or the reason they are missing.
class LocationResult {
  const LocationResult.ok(GeoPoint position, {this.stale = false})
    : pos = position,
      failure = null;

  const LocationResult.failed(LocationFailure this.failure)
    : pos = null,
      stale = false;

  final GeoPoint? pos;
  final LocationFailure? failure;

  /// True when the coordinates come from the last known (not fresh) fix.
  final bool stale;

  bool get ok => pos != null;
}

/// Thin wrapper around geolocator with a full permission flow and clear
/// failure reasons. Nothing is ever uploaded: coordinates stay on the device.
class LocationService {
  const LocationService();

  /// Checks the system location switch and permission (asking the user when
  /// needed), then returns a fresh fix. Falls back to a medium-accuracy fix
  /// and finally to a recent last-known position.
  Future<LocationResult> locate({
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        return const LocationResult.failed(LocationFailure.serviceDisabled);
      }
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.deniedForever) {
        return const LocationResult.failed(
          LocationFailure.permissionDeniedForever,
        );
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.unableToDetermine) {
        return const LocationResult.failed(LocationFailure.permissionDenied);
      }

      // 1) High accuracy, 2) medium accuracy (faster indoors / on mobile data).
      for (final accuracy in const [
        LocationAccuracy.high,
        LocationAccuracy.medium,
      ]) {
        try {
          final pos = await Geolocator.getCurrentPosition(
            locationSettings: LocationSettings(
              accuracy: accuracy,
              timeLimit: timeLimit,
            ),
          );
          if (_valid(pos.latitude, pos.longitude)) {
            return LocationResult.ok(GeoPoint(pos.latitude, pos.longitude));
          }
        } catch (_) {
          // Try the next accuracy or the last known position below.
        }
      }

      // 3) Last known fix, only when it is reasonably recent.
      try {
        final last = await Geolocator.getLastKnownPosition();
        if (last != null && _valid(last.latitude, last.longitude)) {
          final age = DateTime.now().difference(last.timestamp).abs();
          if (age <= const Duration(minutes: 30)) {
            return LocationResult.ok(
              GeoPoint(last.latitude, last.longitude),
              stale: true,
            );
          }
        }
      } catch (_) {
        // Ignore and report a timeout below.
      }
      return const LocationResult.failed(LocationFailure.timeout);
    } on LocationServiceDisabledException {
      return const LocationResult.failed(LocationFailure.serviceDisabled);
    } on PermissionDeniedException {
      return const LocationResult.failed(LocationFailure.permissionDenied);
    } catch (_) {
      return const LocationResult.failed(LocationFailure.unavailable);
    }
  }

  /// Backwards-compatible helper: coordinates or null.
  Future<GeoPoint?> currentPosition({
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    final res = await locate(timeLimit: timeLimit);
    return res.pos;
  }

  /// Opens the system location (GPS) settings.
  Future<bool> openLocationSettings() => Geolocator.openLocationSettings();

  /// Opens the system settings page of this app (permissions).
  Future<bool> openAppSettings() => Geolocator.openAppSettings();

  static bool _valid(double lat, double lng) =>
      lat.isFinite &&
      lng.isFinite &&
      lat.abs() <= 90 &&
      lng.abs() <= 180 &&
      !(lat == 0 && lng == 0);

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
            speedAvailable: p.speed.isFinite && p.speed >= 0,
          ),
        )
        .handleError((Object _) {});
  }
}

/// Overridable in tests so screens can be checked without a GPS plugin.
final locationServiceProvider = Provider<LocationService>(
  (ref) => const LocationService(),
);
