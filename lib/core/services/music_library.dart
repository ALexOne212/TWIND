import '../l10n/l10n.dart';

/// Bundled original music for TWIND. Tracks are synthesized locally by
/// `tools/generate_music.py` (no third-party audio, no network needed).
class Track {
  const Track({
    required this.id,
    required this.title,
    required this.artist,
    required this.asset,
    required this.coverAsset,
    required this.mood,
  });

  final String id;
  final String title;
  final String artist;

  /// Path relative to the Flutter asset root (`assets/`), as audioplayers expects.
  final String asset;
  final String coverAsset;
  final String mood;
}

final List<Track> kPlaylist = [
  Track(
    id: 'night_route',
    title: 'Night Route',
    artist: 'TWIND MUSIC',
    asset: 'audio/night_route.wav',
    coverAsset: 'assets/photos/cover_10.jpg',
    mood: tr('Ночной город · синтвейв'),
  ),
  Track(
    id: 'highway_lights',
    title: 'Highway Lights',
    artist: 'TWIND MUSIC',
    asset: 'audio/highway_lights.wav',
    coverAsset: 'assets/photos/cover_01.jpg',
    mood: tr('Трасса · спокойный драйв'),
  ),
  Track(
    id: 'morning_pass',
    title: 'Morning Pass',
    artist: 'TWIND MUSIC',
    asset: 'audio/morning_pass.wav',
    coverAsset: 'assets/photos/cover_08.jpg',
    mood: tr('Утро · серпантин'),
  ),
];
