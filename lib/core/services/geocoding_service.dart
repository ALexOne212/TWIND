import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/models.dart';
import '../l10n/l10n.dart';
import 'places_service.dart';

/// One search hit from Nominatim.
class GeoSearchResult {
  const GeoSearchResult({
    required this.title,
    required this.subtitle,
    required this.pos,
  });

  final String title;
  final String subtitle;
  final GeoPoint pos;
}

/// Place search through the public Nominatim API of OpenStreetMap.
/// Requests are sent directly from the device with an identifying User-Agent;
/// the service fails softly (returns an empty list on network errors).
class GeocodingService {
  const GeocodingService();

  static const Duration _timeout = Duration(seconds: 15);

  Future<List<GeoSearchResult>> search(
    String query, {
    GeoPoint? near,
    int limit = 6,
  }) async {
    final q = query.trim();
    if (q.length < 2) return const [];
    try {
      final params = <String, String>{
        'format': 'jsonv2',
        'limit': '$limit',
        'q': q,
        'accept-language': isEnglish ? 'en' : 'ru',
      };
      if (near != null) {
        // Prefer results close to the rider without excluding the rest.
        final d = 1.5;
        params['viewbox'] =
            '${(near.lng - d).toStringAsFixed(4)},${(near.lat + d).toStringAsFixed(4)},${(near.lng + d).toStringAsFixed(4)},${(near.lat - d).toStringAsFixed(4)}';
      }
      final uri = Uri.https('nominatim.openstreetmap.org', '/search', params);
      final res = await http
          .get(
            uri,
            headers: const {
              'User-Agent': PlacesService.userAgent,
              'Accept': 'application/json',
            },
          )
          .timeout(_timeout);
      if (res.statusCode != 200) return const [];
      final data = jsonDecode(utf8.decode(res.bodyBytes));
      if (data is! List) return const [];
      final out = <GeoSearchResult>[];
      for (final raw in data) {
        if (raw is! Map) continue;
        final lat = double.tryParse('${raw['lat']}');
        final lng = double.tryParse('${raw['lon']}');
        if (lat == null || lng == null) continue;
        final display = '${raw['display_name'] ?? ''}'.trim();
        final name = '${raw['name'] ?? ''}'.trim();
        final title = name.isNotEmpty ? name : display.split(',').first.trim();
        var subtitle = display;
        if (name.isNotEmpty && display.startsWith('$name, ')) {
          subtitle = display.substring(name.length + 2);
        }
        out.add(
          GeoSearchResult(
            title: title,
            subtitle: subtitle,
            pos: GeoPoint(lat, lng),
          ),
        );
      }
      return out;
    } catch (_) {
      return const [];
    }
  }
}
