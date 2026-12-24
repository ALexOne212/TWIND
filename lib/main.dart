import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/server_client.dart';
import 'data/models.dart';
import 'data/repository.dart';
import 'data/storage.dart';
import 'state/app_controller.dart';

/// Bootstraps local storage (SQLite on Android/iOS, in-memory fallback for
/// tests or if the database cannot be opened), loads the state and starts the app.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Optional SDK bootstrap; the existing local account remains unchanged.
  await ServerClient.initialiseConfigured();

  Storage storage;
  try {
    storage = await SqliteStorage.open();
  } catch (_) {
    storage = MemoryStorage();
  }

  AppRepository repo = AppRepository(storage);
  AppState initial;
  try {
    initial = await repo.load();
  } catch (_) {
    // A corrupted database must never block launch: restart from fresh seed.
    storage = MemoryStorage();
    repo = AppRepository(storage);
    initial = await repo.load();
  }

  runApp(
    ProviderScope(
      overrides: [
        appControllerProvider.overrideWith(() => AppController(repo, initial)),
      ],
      child: const RideOnApp(),
    ),
  );
}
