import '../l10n/l10n.dart';

/// Build-time configuration. No secrets are stored in the repository:
/// everything is injected with `--dart-define=KEY=value` (see env/example.json).
///
/// When these values are empty the app runs locally on the device.
class AppConfig {
  const AppConfig._();

  static const String appVersion = '0.1.0+6';
  static const String appId = 'app.rideon.mobile';

  /// Supabase project (Auth / Postgres / Storage / Realtime).
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Optional MapLibre style (vector tiles) for future use. The map itself is
  /// rendered with flutter_map using OpenStreetMap/CARTO raster tiles.
  static const String mapLibreStyleUrl = String.fromEnvironment(
    'MAPLIBRE_STYLE_URL',
  );

  /// LiveKit WebSocket URL for voice rooms.
  static const String livekitUrl = String.fromEnvironment('LIVEKIT_URL');

  static bool get hasSupabase =>
      supabaseUrl.isNotEmpty && supabaseAnonKey.isNotEmpty;
  static bool get hasMapLibre => mapLibreStyleUrl.isNotEmpty;
  static bool get hasLiveKit => livekitUrl.isNotEmpty;

  static String get serverSummary => hasSupabase
      ? tr('Supabase: ключи сборки заданы, клиент ещё не подключён')
      : tr('Supabase: не подключён');
}
