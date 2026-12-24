import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/services/places_service.dart';
import '../data/models.dart';
import 'app_controller.dart';

/// State of the OpenStreetMap places layer (map + places list + planner).
class PlacesState {
  const PlacesState({
    this.places = const [],
    this.loading = false,
    this.error,
    this.loadedCenter,
    this.fromCache = false,
  });

  final List<Place> places;
  final bool loading;
  final String? error;
  final GeoPoint? loadedCenter;
  final bool fromCache;
}

/// Loads real nearby points of interest from OpenStreetMap (Overpass) and
/// publishes them into [AppState.places] so the map, the places list, route
/// suggestions and the trip planner all work with the same data.
class PlacesController extends Notifier<PlacesState> {
  final PlacesService _service = const PlacesService();
  int _requestId = 0;
  String _key = '';

  @override
  PlacesState build() => const PlacesState();

  Future<void> load(GeoPoint center, {bool force = false}) async {
    final key =
        '${center.lat.toStringAsFixed(3)},${center.lng.toStringAsFixed(3)}';
    if (!force &&
        key == _key &&
        (state.loading || state.places.isNotEmpty || state.error != null)) {
      return;
    }
    _key = key;
    final id = ++_requestId;
    state = PlacesState(
      places: state.places,
      loading: true,
      loadedCenter: center,
    );
    try {
      final res = await _service.nearby(center);
      if (id != _requestId) return;
      state = PlacesState(
        places: res.places,
        loadedCenter: center,
        fromCache: res.fromCache,
      );
      if (res.places.isNotEmpty) {
        ref.read(appControllerProvider.notifier).setNearbyPlaces(res.places);
      }
    } on PlacesException catch (e) {
      if (id != _requestId) return;
      state = PlacesState(
        places: state.places,
        error: e.message,
        loadedCenter: center,
      );
    } catch (e) {
      if (id != _requestId) return;
      state = PlacesState(
        places: state.places,
        error: '$e',
        loadedCenter: center,
      );
    }
  }
}

final placesProvider = NotifierProvider<PlacesController, PlacesState>(
  PlacesController.new,
);
