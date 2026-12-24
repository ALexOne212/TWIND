import '../../data/models.dart';
import '../utils/geo.dart';

/// Privacy rules that are applied on-device before any rider position is shown
/// on the map or in the "nearby" list.
///
/// 1. Location sharing is opt-in: riders only appear when nearby search is on.
/// 2. The home point never leaves the device. Any other rider whose position
///    falls inside the home hiding radius is filtered out, so the home area
///    cannot be triangulated from the map.
bool isHiddenByHome(Settings settings, GeoPoint position) {
  final home = settings.home;
  if (home == null) return false;
  final meters = haversineKm(home, position) * 1000;
  return meters <= settings.hideHomeRadiusM;
}

/// Riders that may be displayed as "nearby" for the current user.
List<Rider> nearbyRiders(AppState state) {
  final settings = state.settings;
  if (!settings.nearbyEnabled) return const [];
  final me = state.me;
  final out = <Rider>[];
  for (final r in state.riders) {
    if (r.isMe) continue;
    if (isHiddenByHome(settings, r.pos)) continue;
    out.add(r);
  }
  out.sort(
    (a, b) => haversineKm(me.pos, a.pos).compareTo(haversineKm(me.pos, b.pos)),
  );
  return out;
}

double distanceKmFromMe(AppState state, GeoPoint p) =>
    haversineKm(state.me.pos, p);

/// Formats a masked, coarse label for UI hints (never the exact home point).
String coarseArea(GeoPoint p) =>
    '${p.lat.toStringAsFixed(1)}••, ${p.lng.toStringAsFixed(1)}••';
