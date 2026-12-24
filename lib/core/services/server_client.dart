import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

/// Initialises the SDK only when explicitly configured; never blocks offline use.
/// Initialisation does not mean the server or social features are connected.
class ServerClient {
  const ServerClient._();

  static Future<bool> initialise({
    required String url,
    required String anonKey,
    Future<void> Function(String url, String key)? initialiseSdk,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.scheme != 'https' || uri.host.isEmpty ||
        uri.userInfo.isNotEmpty || anonKey.trim().isEmpty) {
      return false;
    }
    try {
      if (initialiseSdk != null) {
        await initialiseSdk(url, anonKey);
      } else {
        await Supabase.initialize(url: url, anonKey: anonKey);
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> initialiseConfigured() => initialise(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );
}
