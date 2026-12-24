import 'dart:convert';
import 'dart:math' as math;

import 'package:collection/collection.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/utils/format.dart';
import '../core/utils/gamification.dart';
import '../core/utils/geo.dart';
import '../data/defaults.dart';
import '../data/models.dart';
import '../data/repository.dart';

import '../core/l10n/l10n.dart';
/// Overridden in `main()` with a bootstrapped instance.
final appControllerProvider = NotifierProvider<AppController, AppState>(() {
  throw UnsupportedError('appControllerProvider must be overridden in main()');
});

enum PhotoQuestStatus { ok, notStopped, tooFar, alreadyDone, notFound }

class PhotoQuestResult {
  const PhotoQuestResult(this.status, {this.distanceM = 0, this.xp = 0});
  final PhotoQuestStatus status;
  final double distanceM;
  final int xp;
}

class AppController extends Notifier<AppState> {
  AppController(this.repo, this.initial);

  final AppRepository repo;
  final AppState initial;
  final Set<String> _helpXpAwarded = {};
  final Set<String> _maintenanceXpAwarded = {};

  @override
  AppState build() => initial;

  // ---------------------------------------------------------------- helpers
  AppState get s => state;
  Rider get me => state.me;

  void _bump() => state = state.next();

  void _save(String collection, String id, Map<String, dynamic> json) {
    repo.saveDoc(collection, id, json);
  }

  void _saveSettings() => _save('settings', 'app', state.settings.toJson());

  void _addNotification(String title, String body, String kind) {
    final n = AppNotification(
      id: newId('n'),
      title: title,
      body: body,
      kind: kind,
      time: DateTime.now(),
    );
    state.notifications.insert(0, n);
    _save('notifications', n.id, n.toJson());
  }

  void _awardXp(int xp) {
    if (xp <= 0) return;
    me.xp += xp;
    _save('riders', me.id, me.toJson());
  }

  void _recomputeAchievements() {
    final realKm = state.trips.fold<double>(
      0,
      (a, t) => a + t.distanceKm,
    );

    int progressFor(String id) {
      switch (id) {
        case 'a_start':
          return 1;
        case 'a_garage':
          return state.bikes.isNotEmpty ? 1 : 0;
        case 'a_first_trip':
          return state.trips.isNotEmpty ? 1 : 0;
        case 'a_ten_trips':
          return state.trips.length.clamp(0, 10);
        case 'a_100km':
          return realKm.floor().clamp(0, 100);
        case 'a_500km':
          return realKm.floor().clamp(0, 500);
        case 'a_route':
          return state.routes.any((r) => r.isMine) ? 1 : 0;
        case 'a_helper':
          return state.helpRequests.any((h) => h.respondedByMe) ? 1 : 0;
        case 'a_photo':
          return state.quests.any((q) => q.type == 'photo' && q.isDone) ? 1 : 0;
        case 'a_club':
          return state.clubs.any((c) => c.joined) ? 1 : 0;
        case 'a_storyteller':
          return state.posts
              .where((p) => p.authorId == me.id)
              .length
              .clamp(0, 3);
      }
      return 0;
    }

    for (final a in state.achievements) {
      final next = progressFor(a.id);
      if (next != a.progress) {
        final wasUnlocked = a.unlocked;
        a.progress = next;
        _save('achievements', a.id, a.toJson());
        if (!wasUnlocked && a.unlocked) {
          _addNotification(
            tr('Достижение открыто'),
            '«${a.title}» — ${a.description}.',
            'quest',
          );
        }
      }
    }
  }

  // ------------------------------------------------------------- onboarding
  void completeOnboarding() {
    state.settings.onboarded = true;
    _saveSettings();
    _bump();
  }

  String _hashPassword(String salt, String password) =>
      sha256.convert(utf8.encode('$salt:$password')).toString();

  String _newSalt() {
    final rng = math.Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    return base64Url.encode(bytes);
  }

  /// Local sign-in. Returns null on success or a human-readable error.
  String? login({required String email, required String password}) {
    final e = email.trim().toLowerCase();
    if (!e.contains('@') || !e.contains('.')) {
      return tr('Введите корректный e-mail');
    }
    if (password.length < 6) return tr('Пароль должен быть не короче 6 символов');
    if (!state.settings.hasAccount) {
      return tr('Аккаунт ещё не создан. Зарегистрируйтесь.');
    }
    if (e != state.settings.accountEmail ||
        _hashPassword(state.settings.passwordSalt, password) !=
            state.settings.passwordHash) {
      return tr('Неверный e-mail или пароль');
    }
    state.settings.onboarded = true;
    state.settings.currentUserId = me.id;
    _saveSettings();
    _bump();
    return null;
  }

  String? register({
    required String name,
    required String username,
    required String email,
    required String password,
  }) {
    final n = name.trim();
    final u = username.trim().replaceAll('@', '');
    final e = email.trim().toLowerCase();
    if (n.length < 2) return tr('Укажите имя (минимум 2 символа)');
    if (u.length < 3) return tr('Никнейм должен быть не короче 3 символов');
    if (!e.contains('@') || !e.contains('.')) {
      return tr('Введите корректный e-mail');
    }
    if (password.length < 6) return tr('Пароль должен быть не короче 6 символов');
    if (state.settings.hasAccount) {
      return tr('На этом устройстве уже есть аккаунт. Войдите в него.');
    }

    final salt = _newSalt();
    me.name = n;
    me.username = u;
    me.xp = 0;
    me.followers = 0;
    me.following = 0;
    state.settings.accountEmail = e;
    state.settings.passwordSalt = salt;
    state.settings.passwordHash = _hashPassword(salt, password);
    state.settings.onboarded = true;
    state.settings.currentUserId = me.id;
    _save('riders', me.id, me.toJson());
    _saveSettings();
    _addNotification(
      tr('Добро пожаловать в TWIND'),
      tr('Профиль {0} создан. Данные аккаунта хранятся на этом устройстве.', [n]),
      'system',
    );
    _bump();
    return null;
  }

  void logout() {
    state.settings.onboarded = false;
    state.settings.currentUserId = null;
    _saveSettings();
    _bump();
  }

  void updateProfile({
    required String name,
    required String username,
    required String bio,
    required String city,
    required String bike,
    String? coverAsset,
  }) {
    me.name = name.trim().isEmpty ? me.name : name.trim();
    final u = username.trim().replaceAll('@', '');
    if (u.isNotEmpty) me.username = u;
    me.bio = bio.trim();
    if (city.trim().isNotEmpty) me.city = city.trim();
    me.bike = bike.trim();
    if (coverAsset != null) me.coverAsset = coverAsset;
    _save('riders', me.id, me.toJson());
    _bump();
  }

  /// Replaces ephemeral OpenStreetMap places (ids starting with `osm_`) with
  /// a fresh list from Overpass. User's own saved places are kept untouched.
  void setNearbyPlaces(List<Place> places) {
    state.places.removeWhere((p) => p.id.startsWith('osm_'));
    state.places.addAll(places);
    _bump();
  }

  /// Stores the device's latest known position locally (never uploaded).
  void setMyPosition(GeoPoint p) {
    if ((me.pos.lat - p.lat).abs() < 1e-7 &&
        (me.pos.lng - p.lng).abs() < 1e-7) {
      return;
    }
    me.pos = p;
    _save('riders', me.id, me.toJson());
    _bump();
  }

  void setLanguage(String lang) {
    state.settings.language = lang == 'en' ? 'en' : 'ru';
    _saveSettings();
    _bump();
  }

  void setAppearance({String? color, double? strength, double? opacity, bool? reduceEffects, String? background}) {
    final settings = state.settings;
    if (color != null && const {'orange', 'green', 'blue', 'purple'}.contains(color)) settings.glowColor = color;
    if (strength != null) settings.glowStrength = strength.clamp(0, 1);
    if (opacity != null) settings.glassOpacity = opacity.clamp(0.65, 1);
    if (reduceEffects != null) settings.reduceEffects = reduceEffects;
    if (background != null && const {'black', 'graphite'}.contains(background)) settings.backgroundTone = background;
    _saveSettings();
    _bump();
  }

  void setMapAppearance({String? theme, String? marker}) {
    if (theme != null) {
      state.settings.mapTheme = theme == 'light' ? 'light' : 'dark';
    }
    if (marker != null &&
        const {'arrow', 'sport', 'tour', 'enduro', 'cruiser', 'naked'}
            .contains(marker)) {
      state.settings.mapMarker = marker;
    }
    _saveSettings();
    _bump();
  }

  // ------------------------------------------------------------------- feed
  void toggleLike(String postId) {
    final p = state.postById(postId);
    if (p == null) return;
    p.liked = !p.liked;
    p.likes = math.max(0, p.likes + (p.liked ? 1 : -1));
    _save('posts', p.id, p.toJson());
    _bump();
  }

  void toggleSave(String postId) {
    final p = state.postById(postId);
    if (p == null) return;
    p.saved = !p.saved;
    _save('posts', p.id, p.toJson());
    _bump();
  }

  void toggleFollow(String riderId) {
    final r = state.riderById(riderId);
    if (r == null || r.isMe) return;
    r.isFollowing = !r.isFollowing;
    r.followers = math.max(0, r.followers + (r.isFollowing ? 1 : -1));
    me.following = math.max(0, me.following + (r.isFollowing ? 1 : -1));
    _save('riders', r.id, r.toJson());
    _save('riders', me.id, me.toJson());
    _bump();
  }

  Comment? addComment(String postId, String text) {
    final t = text.trim();
    if (t.isEmpty) return null;
    final post = state.postById(postId);
    if (post == null) return null;
    final c = Comment(
      id: newId('c'),
      postId: postId,
      authorId: me.id,
      text: t,
      createdAt: DateTime.now(),
    );
    state.comments.add(c);
    _save('comments', c.id, c.toJson());
    _awardXp(Xp.comment);
    _recomputeAchievements();
    _bump();
    return c;
  }

  Post addPost({
    required String text,
    String? imageAsset,
    String placeName = '',
    List<String> tags = const [],
  }) {
    final post = Post(
      id: newId('p'),
      authorId: me.id,
      text: text.trim(),
      imageAsset: imageAsset,
      placeName: placeName,
      createdAt: DateTime.now(),
      tags: tags,
    );
    state.posts.insert(0, post);
    _save('posts', post.id, post.toJson());
    _awardXp(Xp.post);
    _recomputeAchievements();
    _bump();
    return post;
  }

  void deletePost(String postId) {
    final p = state.postById(postId);
    if (p == null || p.authorId != me.id) return;
    state.posts.removeWhere((e) => e.id == postId);
    state.comments.removeWhere((c) {
      if (c.postId == postId) {
        repo.deleteDoc('comments', c.id);
        return true;
      }
      return false;
    });
    repo.deleteDoc('posts', postId);
    _bump();
  }

  // ------------------------------------------------------- meets ("кто катает")
  bool toggleMeetJoin(String meetId) {
    final meet = state.meets.where((m) => m.id == meetId).firstOrNull;
    if (meet == null) return false;
    if (meet.joinedIds.contains(me.id)) {
      meet.joinedIds.remove(me.id);
      _save('meets', meet.id, meet.toJson());
      _bump();
      return false;
    }
    if (meet.freeSeats <= 0) return false;
    meet.joinedIds.add(me.id);
    _save('meets', meet.id, meet.toJson());
    _awardXp(Xp.meetJoin);
    _recomputeAchievements();
    _bump();
    return true;
  }

  Meet createMeet({
    required String title,
    required String placeName,
    required GeoPoint pos,
    required DateTime startsAt,
    String description = '',
    int seats = 5,
  }) {
    final meet = Meet(
      id: newId('meet'),
      hostId: me.id,
      title: title.trim(),
      placeName: placeName.trim(),
      pos: pos,
      startsAt: startsAt,
      description: description.trim(),
      seats: seats.clamp(2, 20),
      joinedIds: [me.id],
      tags: [tr('Мой сбор')],
    );
    state.meets.insert(0, meet);
    _save('meets', meet.id, meet.toJson());
    _awardXp(Xp.meetCreate);
    _bump();
    return meet;
  }

  // ------------------------------------------------------------------ routes
  void toggleSavedRoute(String routeId) {
    final r = state.routeById(routeId);
    if (r == null) return;
    r.saved = !r.saved;
    _save('routes', r.id, r.toJson());
    _bump();
  }

  RoutePlan createRoute({
    required String title,
    String description = '',
    String difficulty = 'medium',
    required List<GeoPoint> points,
    List<String> tags = const [],
    String coverAsset = 'assets/photos/cover_01.jpg',
    double? distanceKm,
    int? durationMin,
  }) {
    // Road-routed distance (OSRM) wins over the straight-line estimate.
    final km = (distanceKm != null && distanceKm > 0)
        ? distanceKm
        : polylineKm(points);
    final minutes = (durationMin != null && durationMin > 0)
        ? durationMin
        : math.max(10, (km / 42 * 60).round());
    final route = RoutePlan(
      id: newId('rt'),
      title: title.trim().isEmpty ? tr('Мой маршрут') : title.trim(),
      description: description.trim(),
      authorId: me.id,
      distanceKm: km,
      durationMin: minutes,
      difficulty: difficulty,
      points: points,
      tags: tags,
      coverAsset: coverAsset,
      saved: true,
      isMine: true,
      createdAt: DateTime.now(),
    );
    state.routes.insert(0, route);
    _save('routes', route.id, route.toJson());
    _awardXp(Xp.routeCreate);
    _recomputeAchievements();
    _bump();
    return route;
  }

  void deleteRoute(String routeId) {
    final r = state.routeById(routeId);
    if (r == null || !r.isMine) return;
    state.routes.removeWhere((e) => e.id == routeId);
    if (state.activeRouteId == routeId) state.activeRouteId = null;
    repo.deleteDoc('routes', routeId);
    _bump();
  }

  void setActiveRoute(String? routeId) {
    state.activeRouteId = routeId;
    _bump();
  }

  // ------------------------------------------------------------------- trips
  Trip addTrip({
    required String title,
    required DateTime startedAt,
    required double distanceKm,
    required int durationSec,
    required double maxSpeedKmh,
    required List<GeoPoint> points,
    String note = '',
    String coverAsset = 'assets/photos/cover_09.jpg',
  }) {
    final avg = durationSec > 0 ? distanceKm / (durationSec / 3600) : 0.0;
    const xp = Xp.tripReal;
    final trip = Trip(
      id: newId('tr'),
      title: title.trim().isEmpty ? tr('Поездка') : title.trim(),
      startedAt: startedAt,
      distanceKm: distanceKm,
      durationSec: durationSec,
      avgSpeedKmh: avg,
      maxSpeedKmh: maxSpeedKmh,
      points: points,
      coverAsset: coverAsset,
      xpEarned: xp,
      note: note,
    );
    state.trips.insert(0, trip);
    _save('trips', trip.id, trip.toJson());
    _awardXp(xp);
    _addNotification(
      tr('Поездка записана'),
      tr('«{0}»: {1}. +{2} XP за участие.', [trip.title, formatKm(trip.distanceKm), xp]),
      'trip',
    );
    // Progress of daily distance quest grows with real trips.
    for (final q in state.quests) {
      if (q.id == 'q_daily_km' && !q.isDone) {
        q.progress = math.min(q.target, q.progress + trip.distanceKm.round());
        _save('quests', q.id, q.toJson());
      }
    }
    _recomputeAchievements();
    _bump();
    return trip;
  }

  void deleteTrip(String tripId) {
    state.trips.removeWhere((t) => t.id == tripId);
    repo.deleteDoc('trips', tripId);
    _bump();
  }

  // ------------------------------------------------------------------ garage
  Bike addBike({
    required String name,
    required String brand,
    required String model,
    required int year,
    required int mileageKm,
    required String plate,
    String notes = '',
  }) {
    final bike = Bike(
      id: newId('bike'),
      name: name.trim().isEmpty ? '$brand $model'.trim() : name.trim(),
      brand: brand.trim(),
      model: model.trim(),
      year: year,
      mileageKm: mileageKm,
      plate: plate.trim(),
      coverAsset: photoAsset(state.bikes.length + 1),
      colorValue: 0xFFFF5B20,
      notes: notes.trim(),
      addedAt: DateTime.now(),
    );
    state.bikes.add(bike);
    _save('bikes', bike.id, bike.toJson());
    _awardXp(Xp.bikeAdd);
    _addNotification(
      tr('Мотоцикл в гараже'),
      tr('«{0}» добавлен. Настройте напоминания о ТО.', [bike.name]),
      'garage',
    );
    _recomputeAchievements();
    _bump();
    return bike;
  }

  void deleteBike(String bikeId) {
    state.bikes.removeWhere((b) => b.id == bikeId);
    repo.deleteDoc('bikes', bikeId);
    state.maintenance.removeWhere((m) {
      if (m.bikeId == bikeId) {
        repo.deleteDoc('maintenance', m.id);
        return true;
      }
      return false;
    });
    _bump();
  }

  MaintenanceItem addMaintenance({
    required String bikeId,
    required String title,
    String note = '',
    int? dueKm,
    DateTime? dueDate,
  }) {
    final item = MaintenanceItem(
      id: newId('mt'),
      bikeId: bikeId,
      title: title.trim(),
      note: note.trim(),
      dueKm: dueKm,
      dueDate: dueDate,
    );
    state.maintenance.add(item);
    _save('maintenance', item.id, item.toJson());
    _addNotification(
      tr('Напоминание создано'),
      tr('«{0}»{1}{2}. Напоминание появится в приложении и центре уведомлений.', [item.title, dueKm != null ? tr(' — к {0} км', [dueKm]) : '', dueDate != null ? tr(' — до {0}', [formatDate(dueDate)]) : '']),
      'garage',
    );
    _bump();
    return item;
  }

  void toggleMaintenanceDone(String id) {
    final item = state.maintenance.where((m) => m.id == id).firstOrNull;
    if (item == null) return;
    item.done = !item.done;
    _save('maintenance', item.id, item.toJson());
    if (item.done && _maintenanceXpAwarded.add(item.id)) {
      _awardXp(Xp.maintenanceDone);
      _recomputeAchievements();
    }
    _bump();
  }

  void deleteMaintenance(String id) {
    state.maintenance.removeWhere((m) => m.id == id);
    repo.deleteDoc('maintenance', id);
    _bump();
  }

  // ------------------------------------------------------------------ quests
  bool claimQuest(String questId) {
    final q = state.quests.where((e) => e.id == questId).firstOrNull;
    if (q == null || !q.isDone || q.claimed) return false;
    q.claimed = true;
    _save('quests', q.id, q.toJson());
    _awardXp(q.xp);
    _addNotification(tr('Награда получена'), '«${q.title}»: +${q.xp} XP.', 'quest');
    _bump();
    return true;
  }

  /// Photo quests are confirmed only when the rider confirms a full stop and
  /// their position is inside the quest geofence. The check runs on-device.
  PhotoQuestResult completePhotoQuest(
    String questId, {
    required bool stopped,
    required GeoPoint position,
  }) {
    final q = state.quests.where((e) => e.id == questId).firstOrNull;
    if (q == null || q.pos == null) {
      return const PhotoQuestResult(PhotoQuestStatus.notFound);
    }
    final distM = haversineKm(position, q.pos!) * 1000;
    if (q.isDone) {
      return PhotoQuestResult(PhotoQuestStatus.alreadyDone, distanceM: distM);
    }
    if (!stopped) {
      return PhotoQuestResult(PhotoQuestStatus.notStopped, distanceM: distM);
    }
    if (distM > q.radiusM) {
      return PhotoQuestResult(PhotoQuestStatus.tooFar, distanceM: distM);
    }
    q.progress = q.target;
    q.claimed = true;
    _save('quests', q.id, q.toJson());
    _awardXp(q.xp);
    _addNotification(
      tr('Фото-квест выполнен'),
      tr('«{0}»: остановка подтверждена, геозона пройдена. +{1} XP.', [q.title, q.xp]),
      'quest',
    );
    _recomputeAchievements();
    _bump();
    return PhotoQuestResult(PhotoQuestStatus.ok, distanceM: distM, xp: q.xp);
  }

  // ------------------------------------------------------------------- clubs
  void toggleClubJoin(String clubId) {
    final c = state.clubs.where((e) => e.id == clubId).firstOrNull;
    if (c == null) return;
    c.joined = !c.joined;
    c.members = math.max(0, c.members + (c.joined ? 1 : -1));
    _save('clubs', c.id, c.toJson());
    if (c.joined) {
      _awardXp(Xp.clubJoin);
      _addNotification(
        tr('Вы вступили в клуб'),
        tr('«{0}»: чат клуба и голосовые комнаты доступны во вкладке «Клубы».', [c.name]),
        'club',
      );
      _recomputeAchievements();
    }
    _bump();
  }

  Club createClub({
    required String name,
    required String description,
    String? city,
  }) {
    final chatId = newId('chat');
    final chat = Chat(
      id: chatId,
      title: tr('{0} — чат клуба', [name]),
      isGroup: true,
      clubId: newId('cl'),
      memberIds: [me.id],
      avatarHue: (name.hashCode % 360).toDouble(),
    );
    final club = Club(
      id: chat.clubId!,
      name: name.trim().isEmpty ? tr('Мой клуб') : name.trim(),
      description: description.trim(),
      city: (city == null || city.trim().isEmpty) ? tr('Москва') : city.trim(),
      members: 1,
      coverAsset: photoAsset(state.clubs.length + 2),
      tags: [tr('Новый клуб')],
      joined: true,
      chatId: chatId,
      foundedLabel: tr('создан сегодня'),
    );
    chat.clubId = club.id;
    state.clubs.insert(0, club);
    state.chats.insert(0, chat);
    _save('clubs', club.id, club.toJson());
    _save('chats', chat.id, chat.toJson());
    _bump();
    return club;
  }

  // ------------------------------------------------------------------- chats
  Chat startDirectChat(String riderId) {
    final existing = state.chats
        .where((c) => !c.isGroup && c.memberIds.contains(riderId))
        .firstOrNull;
    if (existing != null) return existing;
    final rider = state.riderById(riderId);
    final chat = Chat(
      id: newId('chat'),
      title: rider?.name ?? tr('Диалог'),
      isGroup: false,
      memberIds: [me.id, riderId],
      avatarHue: rider?.hue ?? 200,
    );
    state.chats.insert(0, chat);
    _save('chats', chat.id, chat.toJson());
    _bump();
    return chat;
  }

  Chat createGroupChat({
    required String title,
    required List<String> memberIds,
  }) {
    final chat = Chat(
      id: newId('chat'),
      title: title.trim().isEmpty ? tr('Новый групповой чат') : title.trim(),
      isGroup: true,
      memberIds: [me.id, ...memberIds],
      avatarHue: (title.hashCode % 360).toDouble(),
    );
    state.chats.insert(0, chat);
    _save('chats', chat.id, chat.toJson());
    _bump();
    return chat;
  }

  void sendMessage(String chatId, String text) {
    final t = text.trim();
    if (t.isEmpty) return;
    final chat = state.chats.where((c) => c.id == chatId).firstOrNull;
    if (chat == null) return;
    final msg = ChatMessage(
      id: newId('m'),
      authorId: me.id,
      text: t,
      time: DateTime.now(),
    );
    chat.messages.add(msg);
    chat.unread = 0;
    _save('chats', chat.id, chat.toJson());
    _awardXp(Xp.chatMessage);
    _bump();
  }

  void markChatRead(String chatId) {
    final chat = state.chats.where((c) => c.id == chatId).firstOrNull;
    if (chat == null || chat.unread == 0) return;
    chat.unread = 0;
    _save('chats', chat.id, chat.toJson());
    _bump();
  }

  /// Removes only the copy stored on this device. No server delivery exists yet.
  void deleteLocalMessage(String chatId, String messageId) {
    final chat = state.chats.where((c) => c.id == chatId).firstOrNull;
    if (chat == null) return;
    final before = chat.messages.length;
    chat.messages.removeWhere((message) => message.id == messageId);
    if (chat.messages.length == before) return;
    _save('chats', chat.id, chat.toJson());
    _bump();
  }

  /// Deletes a local chat without implying deletion for other people.
  void deleteLocalChat(String chatId) {
    final before = state.chats.length;
    state.chats.removeWhere((chat) => chat.id == chatId);
    if (state.chats.length == before) return;
    repo.deleteDoc('chats', chatId);
    _bump();
  }

  // ------------------------------------------------------------- voice rooms
  VoiceRoom createVoiceRoom({
    required String title,
    String topic = '',
    String? clubId,
  }) {
    final room = VoiceRoom(
      id: newId('room'),
      title: title.trim().isEmpty ? tr('Моя комната') : title.trim(),
      topic: topic.trim(),
      clubId: clubId,
      hostId: me.id,
      participantIds: [me.id],
      listeners: 0,
      isLive: false,
      coverAsset: photoAsset(state.rooms.length + 3),
    );
    state.rooms.insert(0, room);
    _save('rooms', room.id, room.toJson());
    _addNotification(
      tr('Комната создана локально'),
      tr('«{0}» сохранена на устройстве. LiveKit не подключён — эфир не ведётся.', [room.title]),
      'system',
    );
    _bump();
    return room;
  }

  // -------------------------------------------------------------------- help
  HelpRequest createHelp({
    required String title,
    required String description,
    required String category,
    required String placeName,
    required GeoPoint pos,
  }) {
    final h = HelpRequest(
      id: newId('h'),
      authorId: me.id,
      title: title.trim(),
      description: description.trim(),
      category: category,
      pos: pos,
      placeName: placeName.trim(),
      createdAt: DateTime.now(),
    );
    state.helpRequests.insert(0, h);
    _save('help_requests', h.id, h.toJson());
    _awardXp(Xp.helpCreate);
    _addNotification(
      tr('Просьба сохранена'),
      tr('Она видна только на этом устройстве. Для оповещения других пользователей нужен сервер Supabase. В экстренной ситуации звоните 112.'),
      'help',
    );
    _bump();
    return h;
  }

  void toggleHelpResponse(String id) {
    final h = state.helpRequests.where((e) => e.id == id).firstOrNull;
    if (h == null || h.authorId == me.id) return;
    if (h.respondedByMe) {
      h.respondedByMe = false;
      h.responders = math.max(0, h.responders - 1);
    } else {
      h.respondedByMe = true;
      h.responders += 1;
      if (_helpXpAwarded.add(id)) {
        _awardXp(Xp.helpRespond);
      }
      for (final q in state.quests) {
        if ((q.id == 'q_daily_help' || q.id == 'q_team_help') && !q.isDone) {
          q.progress = math.min(q.target, q.progress + 1);
          _save('quests', q.id, q.toJson());
        }
      }
      _addNotification(
        tr('Отклик сохранён'),
        tr('Вы откликнулись на «{0}». Свяжитесь с райдером в чате — сообщение о выезде не отправляется автоматически.', [h.title]),
        'help',
      );
    }
    _save('help_requests', h.id, h.toJson());
    _recomputeAchievements();
    _bump();
  }

  void resolveHelp(String id) {
    final h = state.helpRequests.where((e) => e.id == id).firstOrNull;
    if (h == null || h.authorId != me.id) return;
    h.status = h.status == 'resolved' ? 'open' : 'resolved';
    _save('help_requests', h.id, h.toJson());
    _bump();
  }

  // ----------------------------------------------------------- notifications
  void markNotificationRead(String id) {
    final n = state.notifications.where((e) => e.id == id).firstOrNull;
    if (n == null || n.read) return;
    n.read = true;
    _save('notifications', n.id, n.toJson());
    _bump();
  }

  void markAllNotificationsRead() {
    var changed = false;
    for (final n in state.notifications) {
      if (!n.read) {
        n.read = true;
        _save('notifications', n.id, n.toJson());
        changed = true;
      }
    }
    if (changed) _bump();
  }

  // ----------------------------------------------------------------- reports
  void submitReport({
    required String targetType,
    required String targetId,
    required String reason,
    String comment = '',
  }) {
    final r = Report(
      id: newId('rep'),
      targetType: targetType,
      targetId: targetId,
      reason: reason,
      comment: comment.trim(),
      createdAt: DateTime.now(),
    );
    state.reports.add(r);
    _save('reports', r.id, r.toJson());
    _addNotification(
      tr('Жалоба сохранена'),
      tr('Она записана на устройстве и будет отправлена модератору после подключения Supabase. Экстренные ситуации — 112.'),
      'system',
    );
    _bump();
  }

  // -------------------------------------------------------- privacy settings
  void setShowOnMap(bool v) {
    state.settings.showOnMap = v;
    _saveSettings();
    if (v && !state.settings.nearbyEnabled) {
      state.settings.nearbyEnabled = true;
    }
    _bump();
  }

  void setShareWithFriends(bool v) {
    state.settings.shareWithFriends = v;
    _saveSettings();
    _bump();
  }

  void setNearbyEnabled(bool v) {
    state.settings.nearbyEnabled = v;
    _saveSettings();
    _bump();
  }

  void setPushEnabled(bool v) {
    state.settings.pushEnabled = v;
    _saveSettings();
    _bump();
  }

  void setHome(GeoPoint? point, {String label = ''}) {
    state.settings.home = point;
    state.settings.homeLabel = label;
    _saveSettings();
    _bump();
  }

  void setHideHomeRadius(double meters) {
    state.settings.hideHomeRadiusM = meters.clamp(500, 5000).toDouble();
    _saveSettings();
    _bump();
  }

  /// Home coordinates are never exposed: only a coarse masked representation.
  String maskedHome() {
    final h = state.settings.home;
    if (h == null) return tr('не задана');
    final lat = h.lat.toStringAsFixed(1);
    final lng = h.lng.toStringAsFixed(1);
    return '$lat••, $lng••';
  }

  // ------------------------------------------------------------------ resets
  /// Wipes user content while keeping the local account, language and consent
  /// settings. Used by «Сбросить данные» in Settings.
  Future<void> resetUserData() async {
    final old = state.settings;
    final fresh = buildInitialState();
    fresh.settings
      ..onboarded = old.onboarded
      ..currentUserId = old.currentUserId
      ..language = old.language
      ..accountEmail = old.accountEmail
      ..passwordHash = old.passwordHash
      ..passwordSalt = old.passwordSalt
      ..showOnMap = old.showOnMap
      ..shareWithFriends = old.shareWithFriends
      ..nearbyEnabled = old.nearbyEnabled
      ..pushEnabled = old.pushEnabled
      ..hideHomeRadiusM = old.hideHomeRadiusM
      ..home = old.home
      ..homeLabel = old.homeLabel;
    await repo.reset();
    await repo.persistAll(fresh);
    state = fresh;
    _bump();
  }
}
