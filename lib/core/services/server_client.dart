import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_config.dart';

class ServerClient {
  const ServerClient._();

  static bool _ready = false;
  static bool get isReady => _ready;

  static Future<bool> initialise({
    required String url,
    required String anonKey,
    Future<void> Function(String url, String key)? initialiseSdk,
  }) async {
    final uri = Uri.tryParse(url);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty ||
        anonKey.trim().isEmpty) {
      return false;
    }
    try {
      if (initialiseSdk != null) {
        await initialiseSdk(url, anonKey);
      } else {
        await Supabase.initialize(url: url, anonKey: anonKey);
      }
      _ready = true;
      return true;
    } catch (_) {
      _ready = false;
      return false;
    }
  }

  static Future<bool> initialiseConfigured() => initialise(
    url: AppConfig.supabaseUrl,
    anonKey: AppConfig.supabaseAnonKey,
  );

  static Future<ServerAuthResult> signUp({
    required String email,
    required String password,
    required String username,
    required String name,
  }) async {
    if (!_ready) return const ServerAuthResult.unavailable();
    try {
      final response = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {'username': username, 'name': name},
      );
      return ServerAuthResult.success(
        needsEmailConfirmation: response.session == null,
      );
    } on AuthException catch (e) {
      return ServerAuthResult.failure(e.message);
    } catch (_) {
      return const ServerAuthResult.unavailable();
    }
  }

  static Future<ServerAuthResult> signIn({
    required String email,
    required String password,
  }) async {
    if (!_ready) return const ServerAuthResult.unavailable();
    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      return const ServerAuthResult.success();
    } on AuthException catch (e) {
      return ServerAuthResult.failure(e.message);
    } catch (_) {
      return const ServerAuthResult.unavailable();
    }
  }

  static Future<void> signOut() async {
    if (!_ready) return;
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (_) {}
  }
}

class ServerAuthResult {
  const ServerAuthResult.success({this.needsEmailConfirmation = false})
    : available = true,
      error = null;
  const ServerAuthResult.failure(String message)
    : available = true,
      error = message,
      needsEmailConfirmation = false;
  const ServerAuthResult.unavailable()
    : available = false,
      error = null,
      needsEmailConfirmation = false;
  final bool available;
  final String? error;
  final bool needsEmailConfirmation;
  bool get ok => available && error == null;
}
