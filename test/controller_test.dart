import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rideon/core/l10n/l10n.dart';
import 'package:rideon/core/services/privacy.dart';
import 'package:rideon/core/utils/format.dart';
import 'package:rideon/core/utils/gamification.dart';
import 'package:rideon/core/utils/geo.dart';
import 'package:rideon/data/defaults.dart';
import 'package:rideon/data/models.dart';
import 'package:rideon/data/repository.dart';
import 'package:rideon/data/storage.dart';
import 'package:rideon/state/app_controller.dart';

/// Creates a fresh container with an in-memory repository and the clean
/// starting state of a new installation.
({ProviderContainer container, AppController ctrl, AppRepository repo})
makeHarness({AppState? initial}) {
  final repo = AppRepository(MemoryStorage());
  final ctrl = AppController(repo, initial ?? buildInitialState());
  final container = ProviderContainer(
    overrides: [appControllerProvider.overrideWith(() => ctrl)],
  );
  addTearDown(container.dispose);
  // Initialise the notifier (build()) before calling its methods directly.
  container.read(appControllerProvider);
  return (container: container, ctrl: ctrl, repo: repo);
}

/// Registers the local account used by most scenarios.
void signUp(
  AppController ctrl, {
  String name = 'Тест Райдер',
  String username = 'test_rider',
  String email = 'rider@twind.app',
  String password = 'secret1',
}) {
  final err = ctrl.register(
    name: name,
    username: username,
    email: email,
    password: password,
  );
  expect(err, isNull, reason: 'registration should succeed');
}

/// Two other riders near the fallback centre, used by nearby/follow tests.
AppState stateWithRiders() {
  final s = buildInitialState();
  s.riders.addAll([
    Rider(
      id: 'r_near',
      name: 'Райдер Рядом',
      username: 'near',
      followers: 3,
      pos: offsetPoint(kCityCenter, 0.4, 0),
    ),
    Rider(
      id: 'r_far',
      name: 'Райдер Далеко',
      username: 'far',
      followers: 7,
      pos: offsetPoint(kCityCenter, 8, 0),
    ),
  ]);
  return s;
}

void main() {
  setUp(() => setL10nLanguage('ru'));

  group('local account', () {
    test('a fresh install starts locked and without an account', () {
      final h = makeHarness();
      expect(h.ctrl.state.settings.onboarded, isFalse);
      expect(h.ctrl.state.settings.currentUserId, isNull);
      expect(h.ctrl.state.settings.hasAccount, isFalse);
      expect(h.ctrl.state.posts, isEmpty);
      expect(h.ctrl.state.riders.where((r) => !r.isMe), isEmpty);
      expect(h.ctrl.state.riders.where((r) => r.isMe).length, 1);
    });

    test('login requires an existing local account and valid input', () {
      final h = makeHarness();
      expect(
        h.ctrl.login(email: 'bad', password: '123456'),
        isNotNull,
      );
      expect(
        h.ctrl.login(email: 'rider@twind.app', password: '123'),
        isNotNull,
      );
      // No account registered yet.
      expect(
        h.ctrl.login(email: 'rider@twind.app', password: '123456'),
        isNotNull,
      );
      expect(h.ctrl.state.settings.onboarded, isFalse);
    });

    test('register validates input and creates the local profile', () {
      final h = makeHarness();
      expect(
        h.ctrl.register(
          name: 'А',
          username: 'ab',
          email: 'bad',
          password: '1',
        ),
        isNotNull,
      );
      signUp(h.ctrl, name: 'Иван Тест', username: '@ivan_test');

      final me = h.ctrl.state.me;
      expect(me.name, 'Иван Тест');
      expect(me.username, 'ivan_test');
      expect(me.xp, 0);
      expect(me.bike, isEmpty);
      expect(h.ctrl.state.settings.onboarded, isTrue);
      expect(h.ctrl.state.settings.hasAccount, isTrue);
      expect(h.ctrl.state.settings.currentUserId, me.id);
      expect(h.ctrl.state.unreadNotifications, greaterThan(0));

      // A second account cannot be created on the same device.
      expect(
        h.ctrl.register(
          name: 'Другой',
          username: 'other',
          email: 'other@twind.app',
          password: 'secret2',
        ),
        isNotNull,
      );
    });

    test('logout keeps local data and login restores the profile', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final post = h.ctrl.addPost(text: 'Останется на устройстве');

      h.ctrl.logout();
      expect(h.ctrl.state.settings.onboarded, isFalse);
      expect(h.ctrl.state.settings.currentUserId, isNull);
      expect(h.ctrl.state.settings.hasAccount, isTrue);
      expect(h.ctrl.state.posts.any((p) => p.id == post.id), isTrue);

      expect(
        h.ctrl.login(email: 'rider@twind.app', password: 'wrong12'),
        isNotNull,
      );
      expect(
        h.ctrl.login(email: 'rider@twind.app', password: 'secret1'),
        isNull,
      );
      expect(h.ctrl.state.settings.onboarded, isTrue);
      expect(h.ctrl.state.settings.currentUserId, h.ctrl.state.me.id);
    });

    test('completeOnboarding marks the intro as seen', () {
      final h = makeHarness();
      h.ctrl.completeOnboarding();
      expect(h.ctrl.state.settings.onboarded, isTrue);
      // Still no account: the intro can be completed before signing up.
      expect(h.ctrl.state.settings.hasAccount, isFalse);
    });
  });

  group('feed & gamification', () {
    test('post, like and comment award XP and update counters', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final startXp = h.ctrl.state.me.xp;

      final post = h.ctrl.addPost(
        text: 'Тестовая публикация',
        imageAsset: photoAsset(3),
        placeName: 'Смотровая',
        tags: const ['тест'],
      );
      expect(h.ctrl.state.me.xp, startXp + Xp.post);
      expect(h.ctrl.state.posts.first.id, post.id);
      expect(post.likes, 0);

      h.ctrl.toggleLike(post.id);
      expect(h.ctrl.state.postById(post.id)!.liked, isTrue);
      expect(h.ctrl.state.postById(post.id)!.likes, 1);
      h.ctrl.toggleLike(post.id);
      expect(h.ctrl.state.postById(post.id)!.likes, 0);

      final comment = h.ctrl.addComment(post.id, '  Привет, райдер!  ');
      expect(comment, isNotNull);
      expect(comment!.text, 'Привет, райдер!');
      expect(h.ctrl.state.me.xp, startXp + Xp.post + Xp.comment);

      expect(h.ctrl.addComment(post.id, '   '), isNull);
      expect(h.ctrl.state.me.xp, startXp + Xp.post + Xp.comment);

      h.ctrl.deletePost(post.id);
      expect(h.ctrl.state.postById(post.id), isNull);
      expect(h.ctrl.state.comments.any((c) => c.postId == post.id), isFalse);
      // Deleting does not remove XP already earned.
      expect(h.ctrl.state.me.xp, startXp + Xp.post + Xp.comment);
    });

    test('following a rider updates both counters', () {
      final h = makeHarness(initial: stateWithRiders());
      signUp(h.ctrl);
      final rider = h.ctrl.state.riderById('r_near')!;
      final beforeFollowers = rider.followers;
      final beforeFollowing = h.ctrl.state.me.following;

      h.ctrl.toggleFollow(rider.id);
      expect(rider.isFollowing, isTrue);
      expect(rider.followers, beforeFollowers + 1);
      expect(h.ctrl.state.me.following, beforeFollowing + 1);

      h.ctrl.toggleFollow(rider.id);
      expect(rider.isFollowing, isFalse);
      expect(rider.followers, beforeFollowers);
      expect(h.ctrl.state.me.following, beforeFollowing);
    });
  });

  group('trips', () {
    test('every recorded trip awards +20 XP and grows the daily quest', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final startXp = h.ctrl.state.me.xp;

      final trip = h.ctrl.addTrip(
        title: 'Реальная поездка',
        startedAt: DateTime(2026, 5, 2),
        distanceKm: 42.5,
        durationSec: 3000,
        maxSpeedKmh: 95,
        points: const [kCityCenter],
      );
      expect(trip.xpEarned, Xp.tripReal);
      expect(trip.avgSpeedKmh, closeTo(51, 0.1));
      expect(h.ctrl.state.me.xp, startXp + Xp.tripReal);

      final notif = h.ctrl.state.notifications.firstWhere(
        (n) => n.title == 'Поездка записана',
      );
      expect(notif.body, contains('42'));

      final daily = h.ctrl.state.quests.firstWhere((q) => q.id == 'q_daily_km');
      expect(daily.progress, daily.target);
      expect(daily.isDone, isTrue);

      h.ctrl.addTrip(
        title: 'Вторая поездка',
        startedAt: DateTime(2026, 5, 3),
        distanceKm: 10,
        durationSec: 1200,
        maxSpeedKmh: 60,
        points: const [],
      );
      expect(h.ctrl.state.me.xp, startXp + Xp.tripReal * 2);

      h.ctrl.deleteTrip(trip.id);
      expect(h.ctrl.state.trips.any((t) => t.id == trip.id), isFalse);
      // XP already earned is not taken away.
      expect(h.ctrl.state.me.xp, startXp + Xp.tripReal * 2);
    });
  });

  group('photo quests', () {
    AppState stateWithPhotoQuest() {
      final s = buildInitialState();
      s.quests.add(
        Quest(
          id: 'q_photo_test',
          title: 'Фото у моста',
          type: 'photo',
          xp: 35,
          target: 1,
          pos: offsetPoint(kCityCenter, 1.2, 0),
          radiusM: 300,
        ),
      );
      return s;
    }

    test('requires a stop and position inside the geofence', () {
      final h = makeHarness(initial: stateWithPhotoQuest());
      signUp(h.ctrl);
      final quest = h.ctrl.state.quests.firstWhere(
        (q) => q.id == 'q_photo_test',
      );
      final startXp = h.ctrl.state.me.xp;

      final notStopped = h.ctrl.completePhotoQuest(
        quest.id,
        stopped: false,
        position: quest.pos!,
      );
      expect(notStopped.status, PhotoQuestStatus.notStopped);
      expect(h.ctrl.state.me.xp, startXp);

      final tooFar = h.ctrl.completePhotoQuest(
        quest.id,
        stopped: true,
        position: kCityCenter,
      );
      expect(tooFar.status, PhotoQuestStatus.tooFar);
      expect(tooFar.distanceM, greaterThan(quest.radiusM));
      expect(h.ctrl.state.me.xp, startXp);

      final ok = h.ctrl.completePhotoQuest(
        quest.id,
        stopped: true,
        position: quest.pos!,
      );
      expect(ok.status, PhotoQuestStatus.ok);
      expect(ok.xp, quest.xp);
      expect(ok.distanceM, 0);
      expect(h.ctrl.state.me.xp, startXp + quest.xp);
      expect(
        h.ctrl.state.quests.firstWhere((q) => q.id == quest.id).isDone,
        isTrue,
      );

      final again = h.ctrl.completePhotoQuest(
        quest.id,
        stopped: true,
        position: quest.pos!,
      );
      expect(again.status, PhotoQuestStatus.alreadyDone);
      expect(h.ctrl.state.me.xp, startXp + quest.xp);
    });

    test('unknown or non-photo quest returns notFound', () {
      final h = makeHarness();
      signUp(h.ctrl);
      expect(
        h.ctrl
            .completePhotoQuest('nope', stopped: true, position: kCityCenter)
            .status,
        PhotoQuestStatus.notFound,
      );
      expect(
        h.ctrl
            .completePhotoQuest(
              'q_daily_km',
              stopped: true,
              position: kCityCenter,
            )
            .status,
        PhotoQuestStatus.notFound,
      );
    });

    test('claimQuest only pays out for a completed, unclaimed quest', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final quest = h.ctrl.state.quests.firstWhere((q) => q.id == 'q_daily_km');
      expect(h.ctrl.claimQuest(quest.id), isFalse);
      quest.progress = quest.target;
      final xp = h.ctrl.state.me.xp;
      expect(h.ctrl.claimQuest(quest.id), isTrue);
      expect(h.ctrl.state.me.xp, xp + quest.xp);
      expect(h.ctrl.claimQuest(quest.id), isFalse);
    });
  });

  group('garage & maintenance', () {
    test('adding a bike and completing maintenance award XP', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final startXp = h.ctrl.state.me.xp;
      final bikeCount = h.ctrl.state.bikes.length;

      final bike = h.ctrl.addBike(
        name: '',
        brand: 'Honda',
        model: 'CB500F',
        year: 2022,
        mileageKm: 12000,
        plate: 'А123ВС 77',
      );
      expect(bike.name, 'Honda CB500F');
      expect(h.ctrl.state.bikes.length, bikeCount + 1);
      expect(h.ctrl.state.me.xp, startXp + Xp.bikeAdd);

      final item = h.ctrl.addMaintenance(
        bikeId: bike.id,
        title: 'Замена масла',
        dueKm: 15000,
      );
      h.ctrl.toggleMaintenanceDone(item.id);
      expect(item.done, isTrue);
      expect(h.ctrl.state.me.xp, startXp + Xp.bikeAdd + Xp.maintenanceDone);

      // Unchecking does not award XP a second time.
      h.ctrl.toggleMaintenanceDone(item.id);
      h.ctrl.toggleMaintenanceDone(item.id);
      expect(h.ctrl.state.me.xp, startXp + Xp.bikeAdd + Xp.maintenanceDone);

      h.ctrl.deleteBike(bike.id);
      expect(h.ctrl.state.bikes.any((b) => b.id == bike.id), isFalse);
      expect(h.ctrl.state.maintenance.any((m) => m.bikeId == bike.id), isFalse);
    });
  });

  group('privacy settings', () {
    test('location is opt-in and turning map visibility on enables nearby', () {
      final h = makeHarness(initial: stateWithRiders());
      signUp(h.ctrl);
      final s = h.ctrl.state.settings;
      expect(s.showOnMap, isFalse);
      expect(s.shareWithFriends, isFalse);
      expect(nearbyRiders(h.ctrl.state), isNotEmpty);

      h.ctrl.setNearbyEnabled(false);
      expect(nearbyRiders(h.ctrl.state), isEmpty);
      h.ctrl.setShowOnMap(true);
      expect(h.ctrl.state.settings.showOnMap, isTrue);
      expect(h.ctrl.state.settings.nearbyEnabled, isTrue);
      expect(nearbyRiders(h.ctrl.state), isNotEmpty);

      h.ctrl.setShareWithFriends(true);
      expect(h.ctrl.state.settings.shareWithFriends, isTrue);

      h.ctrl.setShowOnMap(false);
      expect(h.ctrl.state.settings.showOnMap, isFalse);
    });

    test('nearby riders are sorted by distance and respect the home mask', () {
      final h = makeHarness(initial: stateWithRiders());
      signUp(h.ctrl);
      final riders = nearbyRiders(h.ctrl.state);
      expect(riders.any((r) => r.isMe), isFalse);
      expect(riders.first.id, 'r_near');

      final near = h.ctrl.state.riderById('r_near')!;
      h.ctrl.setHome(near.pos, label: 'Мой дом');
      expect(h.ctrl.state.settings.hasHome, isTrue);
      final masked = h.ctrl.maskedHome();
      expect(masked, contains('••'));
      expect(masked, isNot(contains(near.pos.lat.toStringAsFixed(3))));
      expect(masked, isNot(contains(near.pos.lng.toStringAsFixed(3))));

      // The rider at the home address is hidden from the nearby list.
      expect(nearbyRiders(h.ctrl.state).any((r) => r.id == 'r_near'), isFalse);

      h.ctrl.setHome(null);
      expect(h.ctrl.state.settings.hasHome, isFalse);
      expect(nearbyRiders(h.ctrl.state).any((r) => r.id == 'r_near'), isTrue);
    });

    test('the hiding radius is clamped to a safe range', () {
      final h = makeHarness();
      signUp(h.ctrl);
      h.ctrl.setHideHomeRadius(50);
      expect(h.ctrl.state.settings.hideHomeRadiusM, 500);
      h.ctrl.setHideHomeRadius(999999);
      expect(h.ctrl.state.settings.hideHomeRadiusM, 5000);
    });

    test('push and language preferences persist in state', () {
      final h = makeHarness();
      h.ctrl.setPushEnabled(false);
      expect(h.ctrl.state.settings.pushEnabled, isFalse);
      h.ctrl.setLanguage('en');
      expect(h.ctrl.state.settings.language, 'en');
      h.ctrl.setLanguage('de');
      expect(h.ctrl.state.settings.language, 'ru');
    });
  });

  group('places', () {
    test('nearby OSM places replace previous ones, own places stay', () {
      final h = makeHarness();
      signUp(h.ctrl);
      h.ctrl.state.places.add(
        Place(id: 'own_1', name: 'Моё место', category: 'cafe', pos: kCityCenter),
      );

      h.ctrl.setNearbyPlaces([
        Place(id: 'osm_1', name: 'Кафе OSM', category: 'cafe', pos: kCityCenter),
        Place(id: 'osm_2', name: 'Парк OSM', category: 'park', pos: kCityCenter),
      ]);
      expect(h.ctrl.state.places.length, 3);
      expect(h.ctrl.state.placeById('own_1'), isNotNull);
      expect(h.ctrl.state.placeById('osm_1'), isNotNull);

      h.ctrl.setNearbyPlaces([
        Place(id: 'osm_3', name: 'Новое OSM', category: 'bar', pos: kCityCenter),
      ]);
      expect(h.ctrl.state.placeById('own_1'), isNotNull);
      expect(h.ctrl.state.placeById('osm_1'), isNull);
      expect(h.ctrl.state.placeById('osm_3'), isNotNull);
    });

    test('OSM places carry no invented rating', () {
      final place = Place(
        id: 'osm_x',
        name: 'Точка',
        category: 'cafe',
        pos: kCityCenter,
        address: 'ул. Тестовая, 1',
        openingHours: '24/7',
      );
      expect(place.rating, 0);
      final copy = Place.fromJson(place.toJson());
      expect(copy.rating, 0);
      expect(copy.openingHours, '24/7');
    });
  });

  group('notifications & reports', () {
    AppState stateWithNotifications() {
      final s = buildInitialState();
      s.notifications.addAll([
        AppNotification(
          id: 'n_1',
          title: 'Первое',
          body: 'Тело',
          kind: 'system',
          time: DateTime(2026, 1, 1),
        ),
        AppNotification(
          id: 'n_2',
          title: 'Второе',
          body: 'Тело',
          kind: 'system',
          time: DateTime(2026, 1, 2),
        ),
      ]);
      return s;
    }

    test('notifications can be read one by one and in bulk', () {
      final h = makeHarness(initial: stateWithNotifications());
      signUp(h.ctrl);
      final unreadBefore = h.ctrl.state.unreadNotifications;
      expect(unreadBefore, 3); // two sample + welcome notification

      h.ctrl.markNotificationRead('n_1');
      expect(h.ctrl.state.unreadNotifications, unreadBefore - 1);
      h.ctrl.markAllNotificationsRead();
      expect(h.ctrl.state.unreadNotifications, 0);
    });

    test('reports are stored locally with pending status', () {
      final h = makeHarness();
      signUp(h.ctrl);
      h.ctrl.submitReport(
        targetType: 'rider',
        targetId: 'r_near',
        reason: 'Спам',
        comment: 'Тест',
      );
      final report = h.ctrl.state.reports.first;
      expect(report.targetId, 'r_near');
      expect(report.reason, 'Спам');
      expect(report.comment, 'Тест');
      expect(report.status, 'local_pending');
    });
  });

  group('chats, clubs, help, voice', () {
    test('local messages and chats can be deleted independently', () {
      final h = makeHarness(initial: stateWithRiders());
      signUp(h.ctrl);
      final chat = h.ctrl.startDirectChat('r_near');
      h.ctrl.sendMessage(chat.id, 'first');
      h.ctrl.sendMessage(chat.id, 'second');
      final first = chat.messages.first.id;
      h.ctrl.deleteLocalMessage(chat.id, first);
      expect(chat.messages.map((m) => m.text), ['second']);
      h.ctrl.deleteLocalMessage(chat.id, 'missing');
      expect(chat.messages.length, 1);
      h.ctrl.deleteLocalChat(chat.id);
      expect(h.ctrl.state.chats.where((c) => c.id == chat.id), isEmpty);
    });

    test('direct chat is reused and messages award +1 XP', () {
      final h = makeHarness(initial: stateWithRiders());
      signUp(h.ctrl);
      final chat = h.ctrl.startDirectChat('r_near');
      final again = h.ctrl.startDirectChat('r_near');
      expect(again.id, chat.id);

      final xp = h.ctrl.state.me.xp;
      h.ctrl.sendMessage(chat.id, '   ');
      expect(h.ctrl.state.me.xp, xp);
      h.ctrl.sendMessage(chat.id, 'Привет!');
      expect(h.ctrl.state.me.xp, xp + Xp.chatMessage);
      final stored = h.ctrl.state.chats.firstWhere((c) => c.id == chat.id);
      expect(stored.messages.last.text, 'Привет!');
      expect(stored.messages.last.authorId, h.ctrl.state.me.id);

      final xp2 = h.ctrl.state.me.xp;
      final count = stored.messages.length;
      h.ctrl.sendMessage(chat.id, '   ');
      expect(h.ctrl.state.me.xp, xp2);
      expect(stored.messages.length, count);
    });

    test('joining a club awards XP once per join', () {
      final s = buildInitialState();
      s.clubs.add(Club(id: 'cl_test', name: 'Тестовый клуб', members: 4));
      final h = makeHarness(initial: s);
      signUp(h.ctrl);
      final xp = h.ctrl.state.me.xp;
      h.ctrl.toggleClubJoin('cl_test');
      expect(h.ctrl.state.clubs.first.joined, isTrue);
      expect(h.ctrl.state.me.xp, xp + Xp.clubJoin);
      h.ctrl.toggleClubJoin('cl_test');
      expect(h.ctrl.state.me.xp, xp + Xp.clubJoin);
      expect(h.ctrl.state.clubs.first.joined, isFalse);
    });

    test('a created club is joined by its author', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final club = h.ctrl.createClub(name: 'Ночные', description: 'Тест');
      expect(club.joined, isTrue);
      expect(club.members, 1);
      expect(h.ctrl.state.chats.any((c) => c.clubId == club.id), isTrue);
    });

    test('help request, response and resolve', () {
      final s = stateWithRiders();
      s.helpRequests.add(
        HelpRequest(
          id: 'h_other',
          authorId: 'r_near',
          title: 'Нужна помощь',
          category: 'repair',
          pos: kCityCenter,
          createdAt: DateTime(2026, 1, 1),
        ),
      );
      final h = makeHarness(initial: s);
      signUp(h.ctrl);
      final startXp = h.ctrl.state.me.xp;

      final help = h.ctrl.createHelp(
        title: 'Прокол колеса',
        description: 'Нужен совет рядом с шоссе',
        category: 'repair',
        placeName: 'Шоссе',
        pos: kCityCenter,
      );
      expect(h.ctrl.state.me.xp, startXp + Xp.helpCreate);
      expect(help.isResolved, isFalse);

      // Own requests cannot be answered by the author.
      h.ctrl.toggleHelpResponse(help.id);
      expect(
        h.ctrl.state.helpRequests
            .firstWhere((e) => e.id == help.id)
            .respondedByMe,
        isFalse,
      );

      h.ctrl.resolveHelp(help.id);
      expect(
        h.ctrl.state.helpRequests.firstWhere((e) => e.id == help.id).status,
        'resolved',
      );
      h.ctrl.resolveHelp(help.id);
      expect(
        h.ctrl.state.helpRequests.firstWhere((e) => e.id == help.id).isResolved,
        isFalse,
      );

      // Responding to another rider's request awards XP only once.
      final xpBefore = h.ctrl.state.me.xp;
      h.ctrl.toggleHelpResponse('h_other');
      expect(
        h.ctrl.state.helpRequests
            .firstWhere((e) => e.id == 'h_other')
            .respondedByMe,
        isTrue,
      );
      expect(h.ctrl.state.me.xp, xpBefore + Xp.helpRespond);
      h.ctrl.toggleHelpResponse('h_other');
      h.ctrl.toggleHelpResponse('h_other');
      expect(h.ctrl.state.me.xp, xpBefore + Xp.helpRespond);
    });

    test('voice rooms are never marked live without LiveKit', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final room = h.ctrl.createVoiceRoom(title: 'Вечерний чат', topic: 'Тест');
      expect(room.isLive, isFalse);
      expect(h.ctrl.state.rooms.first.id, room.id);
      expect(room.participantIds, contains(h.ctrl.state.me.id));
      expect(
        h.ctrl.state.notifications.first.body,
        contains('LiveKit не подключён'),
      );
    });

    test('meet create & join', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final xp = h.ctrl.state.me.xp;
      final meet = h.ctrl.createMeet(
        title: 'Тестовый сбор',
        placeName: 'Парк',
        pos: kCityCenter,
        startsAt: DateTime(2026, 7, 1, 20),
        seats: 3,
      );
      expect(h.ctrl.state.me.xp, xp + Xp.meetCreate);
      // Host is already in the list, so joining again leaves the meet.
      expect(h.ctrl.toggleMeetJoin(meet.id), isFalse);
      expect(meet.joinedIds.contains(h.ctrl.state.me.id), isFalse);
      expect(h.ctrl.toggleMeetJoin(meet.id), isTrue);
      expect(h.ctrl.state.me.xp, xp + Xp.meetCreate + Xp.meetJoin);
    });
  });

  group('routes', () {
    test('creating a route awards XP and is persisted', () async {
      final h = makeHarness();
      signUp(h.ctrl);
      final xp = h.ctrl.state.me.xp;
      final route = h.ctrl.createRoute(
        title: 'Мой вечерний круг',
        description: 'Тест',
        points: buildTestLoop(),
        difficulty: 'easy',
        tags: const ['Вечер'],
        coverAsset: photoAsset(4),
      );
      expect(route.isMine, isTrue);
      expect(route.distanceKm, greaterThan(0));
      expect(h.ctrl.state.me.xp, xp + Xp.routeCreate);

      // Persisted through the repository queue.
      final reloaded = await h.repo.load();
      expect(reloaded.routes.any((r) => r.id == route.id), isTrue);
      expect(reloaded.me.xp, xp + Xp.routeCreate);
    });

    test('road-routed distance from OSRM wins over the straight line', () {
      final h = makeHarness();
      signUp(h.ctrl);
      final route = h.ctrl.createRoute(
        title: 'По дорогам',
        points: buildTestLoop(),
        distanceKm: 12.5,
        durationMin: 25,
      );
      expect(route.distanceKm, 12.5);
      expect(route.durationMin, 25);
    });

    test('deleting a route removes it from state and storage', () async {
      final h = makeHarness();
      signUp(h.ctrl);
      final route = h.ctrl.createRoute(
        title: 'Удаляемый',
        points: buildTestLoop(),
      );
      h.ctrl.deleteRoute(route.id);
      expect(h.ctrl.state.routeById(route.id), isNull);
      final reloaded = await h.repo.load();
      expect(reloaded.routes.any((r) => r.id == route.id), isFalse);
    });

    test('resetUserData wipes content but keeps the account and language', () async {
      final h = makeHarness();
      signUp(h.ctrl);
      h.ctrl.setLanguage('en');
      h.ctrl.createRoute(title: 'Маршрут', points: buildTestLoop());
      h.ctrl.addPost(text: 'Публикация');
      h.ctrl.setHome(kCityCenter, label: 'Дом');

      await h.ctrl.resetUserData();

      expect(h.ctrl.state.posts, isEmpty);
      expect(h.ctrl.state.routes, isEmpty);
      expect(h.ctrl.state.me.xp, 0);
      expect(h.ctrl.state.settings.onboarded, isTrue);
      expect(h.ctrl.state.settings.currentUserId, 'me');
      expect(h.ctrl.state.settings.language, 'en');
      expect(h.ctrl.state.settings.hasAccount, isTrue);
      // Privacy consents and the home point are kept across the reset.
      expect(h.ctrl.state.settings.hasHome, isTrue);
      expect(h.ctrl.state.trips, isEmpty);
      expect(h.ctrl.state.bikes, isEmpty);
    });
  });

  test('repository round trip preserves settings and profile edits', () async {
    final h = makeHarness();
    signUp(h.ctrl);
    h.ctrl.updateProfile(
      name: 'Новое Имя',
      username: '@new_nick',
      bio: 'О себе',
      city: 'Казань',
      bike: 'KTM 390',
      coverAsset: photoAsset(7),
    );
    h.ctrl.setPushEnabled(false);
    h.ctrl.addBike(
      name: 'Тестовый байк',
      brand: 'KTM',
      model: '390 Duke',
      year: 2023,
      mileageKm: 100,
      plate: 'В001ОР 16',
    );

    final reloaded = await h.repo.load();
    expect(reloaded.me.name, 'Новое Имя');
    expect(reloaded.me.username, 'new_nick');
    expect(reloaded.me.city, 'Казань');
    final saved =
        reloaded.riderById('me') ?? reloaded.riders.firstWhere((r) => r.isMe);
    expect(saved.coverAsset, photoAsset(7));
    expect(reloaded.settings.pushEnabled, isFalse);
    expect(reloaded.settings.onboarded, isTrue);
    expect(reloaded.settings.hasAccount, isTrue);
    expect(reloaded.bikes.any((b) => b.name == 'Тестовый байк'), isTrue);
    expect(
      reloaded.achievements.where((a) => a.unlocked).length,
      greaterThan(0),
    );
    // XP from bikeAdd is preserved across reload.
    expect(reloaded.me.xp, Xp.bikeAdd);
  });

  test('state next() creates a new root object with bumped revision', () {
    // AppState.next() is the change-notification mechanism: the root object
    // must be a new instance so Riverpod notifies listeners.
    final s = buildInitialState();
    final n = s.next();
    expect(identical(s, n), isFalse);
    expect(n.rev, s.rev + 1);
    expect(identical(s.me, n.me), isTrue);
  });
}

List<GeoPoint> buildTestLoop() => buildLoop(kCityCenter, 20, seed: 4);
