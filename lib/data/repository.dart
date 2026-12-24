import 'defaults.dart';
import 'models.dart';
import 'storage.dart';

/// Loads and persists the whole application state through [Storage].
/// Collections mirror future Supabase tables one-to-one.
class AppRepository {
  AppRepository(this.storage);

  final Storage storage;
  Future<void> _queue = Future<void>.value();

  Future<void> _enqueue(Future<void> Function() action) {
    _queue = _queue.then((_) => action()).catchError((Object _) {});
    return _queue;
  }

  Future<AppState> load() async {
    // Wait for pending writes so a reload right after an action is consistent.
    await _queue;
    final all = await storage.loadAll();
    final hasSettings = all['settings']?['app'] != null;
    if (!hasSettings) {
      final fresh = buildInitialState();
      await persistAll(fresh);
      return fresh;
    }

    List<T> parse<T>(
      String collection,
      T Function(Map<String, dynamic>) fromJson,
    ) {
      final docs = all[collection] ?? const <String, Map<String, dynamic>>{};
      return docs.values.map(fromJson).toList();
    }

    AppState state = AppState(
      settings: Settings.fromJson(all['settings']!['app']!),
      riders: parse('riders', Rider.fromJson),
      posts: parse('posts', Post.fromJson),
      comments: parse('comments', Comment.fromJson),
      routes: parse('routes', RoutePlan.fromJson),
      places: parse('places', Place.fromJson),
      trips: parse('trips', Trip.fromJson),
      clubs: parse('clubs', Club.fromJson),
      chats: parse('chats', Chat.fromJson),
      rooms: parse('rooms', VoiceRoom.fromJson),
      quests: parse('quests', Quest.fromJson),
      achievements: parse('achievements', Achievement.fromJson),
      bikes: parse('bikes', Bike.fromJson),
      maintenance: parse('maintenance', MaintenanceItem.fromJson),
      helpRequests: parse('help_requests', HelpRequest.fromJson),
      meets: parse('meets', Meet.fromJson),
      notifications: parse('notifications', AppNotification.fromJson),
      reports: parse('reports', Report.fromJson),
    );

    // Defensive repair: the device owner's rider must always exist, otherwise
    // the app restores the missing profile instead of crashing on launch.
    // Empty quest/achievement catalogues are repopulated as well.
    final fresh = buildInitialState();
    if (state.riders.isEmpty || state.riders.every((r) => !r.isMe)) {
      state.riders.insert(0, fresh.me);
    }
    if (state.quests.isEmpty) state.quests.addAll(fresh.quests);
    if (state.achievements.isEmpty) {
      state.achievements.addAll(fresh.achievements);
    }
    return state;
  }

  Future<void> persistAll(AppState s) async {
    await _enqueue(() async {
      await storage.clear();
      await storage.put('settings', 'app', s.settings.toJson());
      for (final r in s.riders) {
        await storage.put('riders', r.id, r.toJson());
      }
      for (final p in s.posts) {
        await storage.put('posts', p.id, p.toJson());
      }
      for (final c in s.comments) {
        await storage.put('comments', c.id, c.toJson());
      }
      for (final r in s.routes) {
        await storage.put('routes', r.id, r.toJson());
      }
      for (final p in s.places) {
        await storage.put('places', p.id, p.toJson());
      }
      for (final t in s.trips) {
        await storage.put('trips', t.id, t.toJson());
      }
      for (final c in s.clubs) {
        await storage.put('clubs', c.id, c.toJson());
      }
      for (final c in s.chats) {
        await storage.put('chats', c.id, c.toJson());
      }
      for (final r in s.rooms) {
        await storage.put('rooms', r.id, r.toJson());
      }
      for (final q in s.quests) {
        await storage.put('quests', q.id, q.toJson());
      }
      for (final a in s.achievements) {
        await storage.put('achievements', a.id, a.toJson());
      }
      for (final b in s.bikes) {
        await storage.put('bikes', b.id, b.toJson());
      }
      for (final m in s.maintenance) {
        await storage.put('maintenance', m.id, m.toJson());
      }
      for (final h in s.helpRequests) {
        await storage.put('help_requests', h.id, h.toJson());
      }
      for (final m in s.meets) {
        await storage.put('meets', m.id, m.toJson());
      }
      for (final n in s.notifications) {
        await storage.put('notifications', n.id, n.toJson());
      }
      for (final r in s.reports) {
        await storage.put('reports', r.id, r.toJson());
      }
    });
  }

  Future<void> saveDoc(
    String collection,
    String id,
    Map<String, dynamic> data,
  ) => _enqueue(() => storage.put(collection, id, data));

  Future<void> deleteDoc(String collection, String id) =>
      _enqueue(() => storage.delete(collection, id));

  Future<void> reset() async {
    await _enqueue(() => storage.clear());
  }
}
