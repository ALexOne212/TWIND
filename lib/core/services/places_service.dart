import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/models.dart';
import '../l10n/l10n.dart';
import '../utils/format.dart';
import '../utils/geo.dart';

/// Thrown when no OpenStreetMap data source could be reached.
class PlacesException implements Exception {
  const PlacesException(this.message);
  final String message;

  @override
  String toString() => message;
}

class PlacesResult {
  const PlacesResult(this.places, {this.fromCache = false});
  final List<Place> places;
  final bool fromCache;
}

class _CacheEntry {
  const _CacheEntry(this.places, this.time);
  final List<Place> places;
  final DateTime time;
}

/// Fetches real points of interest from OpenStreetMap through the public
/// Overpass API. No API key is required; requests are sent directly from the
/// device and cached in memory for a few minutes.
class PlacesService {
  const PlacesService();

  /// Identifies the app to public OSM services, as their usage policies ask.
  static const String userAgent = 'TWIND/0.1.0 (app.rideon.mobile)';

  /// Public Overpass mirrors, tried in order.
  static const List<String> _mirrors = [
    'https://overpass.openstreetmap.fr/api/interpreter',
    'https://overpass-api.de/api/interpreter',
    'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
  ];

  static const Duration _attemptTimeout = Duration(seconds: 14);
  static const Duration _cacheTtl = Duration(minutes: 10);
  static const int _maxPerCategory = 16;

  static final Map<String, _CacheEntry> _memory = {};
  static final Map<String, Place> _catalog = {};

  /// Returns a place previously received from Overpass in this session.
  static Place? cached(String id) => _catalog[id];

  static String _around(String category) {
    switch (category) {
      case 'cafe':
        return 'nwr["amenity"="cafe"]';
      case 'fuel':
        return 'nwr["amenity"="fuel"]';
      case 'wash':
        return 'nwr["amenity"="car_wash"]';
      case 'view':
        return 'nwr["tourism"="viewpoint"]';
      case 'photo':
        return r'nwr["tourism"~"^(attraction|artwork|gallery|museum)$"]';
      case 'nature':
        return r'nwr["leisure"~"^(park|nature_reserve|garden)$"]';
      case 'road':
        return r'nwr["highway"~"^(rest_area|services)$"]';
      case 'service':
        return r'nwr["shop"~"^(motorcycle|motorcycle_repair|bicycle|bicycle_repair|car_repair|tyres)$"]';
      default:
        return '';
    }
  }

  static const List<String> _allCategories = [
    'cafe',
    'fuel',
    'view',
    'nature',
    'photo',
    'wash',
    'service',
    'road',
  ];

  static int radiusFor(String category) =>
      category == 'all' ? 3000 : 4500;

  static String _buildQuery(GeoPoint center, String category, int radiusM) {
    final around = 'around:$radiusM,${center.lat.toStringAsFixed(5)},${center.lng.toStringAsFixed(5)}';
    final cats = category == 'all' ? _allCategories : [category];
    final clauses = <String>[];
    for (final c in cats) {
      final sel = _around(c);
      if (sel.isEmpty) continue;
      clauses.add('  $sel($around);');
    }
    return '[out:json][timeout:20];\n(\n${clauses.join('\n')}\n);\nout center 90;';
  }

  /// Loads named places around [center]. Throws [PlacesException] when every
  /// mirror fails; cached results are returned for 10 minutes.
  Future<PlacesResult> nearby(
    GeoPoint center, {
    String category = 'all',
  }) {
    final key =
        '${center.lat.toStringAsFixed(3)},${center.lng.toStringAsFixed(3)},$category';
    final hit = _memory[key];
    if (hit != null &&
        DateTime.now().difference(hit.time) < _cacheTtl) {
      return Future.value(PlacesResult(hit.places, fromCache: true));
    }
    final pending = _inFlight[key];
    if (pending != null) return pending;
    final future = _fetch(center, category, key, hit);
    _inFlight[key] = future;
    void clear() {
      if (identical(_inFlight[key], future)) _inFlight.remove(key);
    }

    future.then((_) => clear(), onError: (Object _) => clear());
    return future;
  }

  static final Map<String, Future<PlacesResult>> _inFlight = {};

  Future<PlacesResult> _fetch(
    GeoPoint center,
    String category,
    String key,
    _CacheEntry? hit,
  ) async {
    final query = _buildQuery(center, category, radiusFor(category));
    Object? lastError;
    for (final mirror in _mirrors) {
      try {
        final res = await http
            .post(
              Uri.parse(mirror),
              headers: const {
                'User-Agent': userAgent,
                'Accept': 'application/json',
                'Content-Type': 'application/x-www-form-urlencoded; charset=utf-8',
              },
              body: {'data': query},
            )
            .timeout(_attemptTimeout);
        if (res.statusCode != 200) {
          lastError = 'HTTP ${res.statusCode}';
          continue;
        }
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is! Map || decoded['elements'] is! List) {
          lastError = 'unexpected response';
          continue;
        }
        final places = _parse(decoded['elements'] as List, center);
        _memory[key] = _CacheEntry(places, DateTime.now());
        return PlacesResult(places);
      } catch (e) {
        lastError = e;
      }
    }
    // Fall back to stale cache if the mirrors are temporarily unreachable.
    if (hit != null) return PlacesResult(hit.places, fromCache: true);
    throw PlacesException(
      tr('Не удалось связаться с OpenStreetMap (Overpass): {0}', ['$lastError']),
    );
  }

  List<Place> _parse(List<dynamic> elements, GeoPoint center) {
    final out = <Place>[];
    final seen = <String>{};
    final perCategory = <String, int>{};
    for (final raw in elements) {
      if (raw is! Map) continue;
      final tagsRaw = raw['tags'];
      if (tagsRaw is! Map) continue;
      final tags = <String, String>{};
      tagsRaw.forEach((k, v) {
        if (v != null) tags['$k'] = '$v';
      });
      final name = (tags['name'] ?? tags['brand'] ?? '').trim();
      if (name.isEmpty) continue;
      double? lat = _toDouble(raw['lat']);
      double? lng = _toDouble(raw['lon']);
      if (lat == null || lng == null) {
        final c = raw['center'];
        if (c is Map) {
          lat = _toDouble(c['lat']);
          lng = _toDouble(c['lon']);
        }
      }
      if (lat == null || lng == null) continue;
      if (lat.abs() > 90 || lng.abs() > 180) continue;
      final type = '${raw['type'] ?? 'node'}';
      final id = 'osm_${type}_${raw['id']}';
      if (!seen.add(id)) continue;
      final category = _categoryOf(tags);
      final count = perCategory[category] ?? 0;
      if (count >= _maxPerCategory) continue;
      perCategory[category] = count + 1;

      final place = Place(
        id: id,
        name: name,
        category: category,
        pos: GeoPoint(lat, lng),
        rating: 0,
        photoAsset: photoAsset((id.hashCode.abs() % 12) + 1),
        address: _addressOf(tags),
        openingHours: (tags['opening_hours'] ?? '').trim(),
        phone: (tags['phone'] ?? tags['contact:phone'] ?? '').trim(),
        website: (tags['website'] ?? tags['contact:website'] ?? '').trim(),
        cuisine: (tags['cuisine'] ?? '').trim(),
        note: (tags['description:${isEnglish ? 'en' : 'ru'}'] ??
                tags['description'] ??
                '')
            .trim(),
      );
      out.add(place);
      _catalog[id] = place;
    }
    out.sort(
      (a, b) => haversineKm(center, a.pos).compareTo(haversineKm(center, b.pos)),
    );
    return out;
  }

  static double? _toDouble(Object? v) {
    if (v is num) return v.toDouble();
    if (v is String) return double.tryParse(v);
    return null;
  }

  static String _categoryOf(Map<String, String> t) {
    final amenity = t['amenity'] ?? '';
    if (amenity == 'cafe') return 'cafe';
    if (amenity == 'fuel') return 'fuel';
    if (amenity == 'car_wash') return 'wash';
    final tourism = t['tourism'] ?? '';
    if (tourism == 'viewpoint') return 'view';
    if (tourism == 'attraction' ||
        tourism == 'artwork' ||
        tourism == 'gallery' ||
        tourism == 'museum') {
      return 'photo';
    }
    final leisure = t['leisure'] ?? '';
    if (leisure == 'park' ||
        leisure == 'nature_reserve' ||
        leisure == 'garden') {
      return 'nature';
    }
    final shop = t['shop'] ?? '';
    if (shop.isNotEmpty) return 'service';
    final highway = t['highway'] ?? '';
    if (highway == 'rest_area' || highway == 'services') return 'road';
    return 'service';
  }

  static String _addressOf(Map<String, String> t) {
    final full = (t['addr:full'] ?? '').trim();
    if (full.isNotEmpty) return full;
    final street = (t['addr:street'] ?? '').trim();
    final house = (t['addr:housenumber'] ?? '').trim();
    final city = (t['addr:city'] ?? '').trim();
    final parts = <String>[];
    if (street.isNotEmpty) {
      parts.add(house.isEmpty ? street : '$street, $house');
    } else if (house.isNotEmpty) {
      parts.add(house);
    }
    if (city.isNotEmpty && !parts.any((p) => p.contains(city))) parts.add(city);
    if (parts.isEmpty) {
      final place = (t['addr:place'] ?? '').trim();
      if (place.isNotEmpty) parts.add(place);
    }
    return parts.join(', ');
  }
}
