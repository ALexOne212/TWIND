import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Document storage used by the local repository.
/// Collections mirror future Supabase tables: riders, posts, comments, trips...
abstract class Storage {
  Future<Map<String, Map<String, Map<String, dynamic>>>> loadAll();
  Future<void> put(String collection, String id, Map<String, dynamic> data);
  Future<void> delete(String collection, String id);
  Future<void> clear();
  Future<void> close();
}

/// SQLite implementation (sqflite) — the primary local database on Android/iOS.
class SqliteStorage implements Storage {
  SqliteStorage._(this._db);

  final Database _db;

  static Future<SqliteStorage> open({String name = 'rideon.db'}) async {
    final dir = await getDatabasesPath();
    final path = p.join(dir, name);
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS docs (
            collection TEXT NOT NULL,
            id TEXT NOT NULL,
            data TEXT NOT NULL,
            updated_at INTEGER NOT NULL,
            PRIMARY KEY (collection, id)
          )
        ''');
        await db.execute(
          'CREATE INDEX IF NOT EXISTS idx_docs_collection ON docs(collection)',
        );
      },
    );
    return SqliteStorage._(db);
  }

  @override
  Future<Map<String, Map<String, Map<String, dynamic>>>> loadAll() async {
    final rows = await _db.query('docs');
    final result = <String, Map<String, Map<String, dynamic>>>{};
    for (final row in rows) {
      final collection = row['collection'] as String;
      final id = row['id'] as String;
      final raw = row['data'] as String;
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          result.putIfAbsent(collection, () => {})[id] =
              Map<String, dynamic>.from(decoded);
        }
      } catch (_) {
        // Skip corrupted documents instead of crashing the whole app.
      }
    }
    return result;
  }

  @override
  Future<void> put(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    await _db.insert('docs', {
      'collection': collection,
      'id': id,
      'data': jsonEncode(data),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  @override
  Future<void> delete(String collection, String id) async {
    await _db.delete(
      'docs',
      where: 'collection = ? AND id = ?',
      whereArgs: [collection, id],
    );
  }

  @override
  Future<void> clear() async {
    await _db.delete('docs');
  }

  @override
  Future<void> close() async {
    await _db.close();
  }
}

/// In-memory storage used by unit tests and as a safety fallback.
class MemoryStorage implements Storage {
  final Map<String, Map<String, Map<String, dynamic>>> _docs = {};

  @override
  Future<Map<String, Map<String, Map<String, dynamic>>>> loadAll() async {
    return {
      for (final c in _docs.entries)
        c.key: {
          for (final d in c.value.entries)
            d.key: Map<String, dynamic>.from(d.value),
        },
    };
  }

  @override
  Future<void> put(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) async {
    _docs.putIfAbsent(collection, () => {})[id] = Map<String, dynamic>.from(
      data,
    );
  }

  @override
  Future<void> delete(String collection, String id) async {
    _docs[collection]?.remove(id);
  }

  @override
  Future<void> clear() async => _docs.clear();

  @override
  Future<void> close() async {}
}
