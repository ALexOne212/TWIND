import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:rideon/app.dart';
import 'package:rideon/core/l10n/l10n.dart';
import 'package:rideon/core/router/app_router.dart';
import 'package:rideon/core/services/location_service.dart';
import 'package:rideon/core/services/routing_service.dart';
import 'package:rideon/data/defaults.dart';
import 'package:rideon/data/models.dart';
import 'package:rideon/data/repository.dart';
import 'package:rideon/data/storage.dart';
import 'package:rideon/features/assistant/assistant_screen.dart';
import 'package:rideon/features/auth/auth_screen.dart';
import 'package:rideon/features/chats/chat_detail_screen.dart';
import 'package:rideon/features/chats/chats_screen.dart';
import 'package:rideon/features/clubs/club_detail_screen.dart';
import 'package:rideon/features/clubs/clubs_screen.dart';
import 'package:rideon/features/feed/compose_post_screen.dart';
import 'package:rideon/features/feed/feed_screen.dart';
import 'package:rideon/features/feed/post_detail_screen.dart';
import 'package:rideon/features/garage/bike_detail_screen.dart';
import 'package:rideon/features/garage/garage_screen.dart';
import 'package:rideon/features/help/help_detail_screen.dart';
import 'package:rideon/features/help/help_new_screen.dart';
import 'package:rideon/features/help/help_screen.dart';
import 'package:rideon/features/map/map_screen.dart';
import 'package:rideon/features/meets/who_rides_screen.dart';
import 'package:rideon/features/notifications/notifications_screen.dart';
import 'package:rideon/features/onboarding/onboarding_screen.dart';
import 'package:rideon/features/places/place_detail_screen.dart';
import 'package:rideon/features/places/places_screen.dart';
import 'package:rideon/features/profile/edit_profile_screen.dart';
import 'package:rideon/features/profile/profile_screen.dart';
import 'package:rideon/features/profile/user_profile_screen.dart';
import 'package:rideon/features/quests/achievements_screen.dart';
import 'package:rideon/features/quests/quests_screen.dart';
import 'package:rideon/features/rides/ride_mode_screen.dart';
import 'package:rideon/features/routes/route_create_screen.dart';
import 'package:rideon/features/routes/route_detail_screen.dart';
import 'package:rideon/features/routes/routes_screen.dart';
import 'package:rideon/features/routes/surprise_screen.dart';
import 'package:rideon/features/settings/privacy_screen.dart';
import 'package:rideon/features/settings/settings_screen.dart';
import 'package:rideon/features/stats/stats_screen.dart';
import 'package:rideon/features/trips/trip_detail_screen.dart';
import 'package:rideon/features/voice/voice_room_screen.dart';
import 'package:rideon/features/voice/voice_rooms_screen.dart';
import 'package:rideon/state/app_controller.dart';
import 'package:rideon/widgets/ride_map.dart';

/// A phone-sized viewport (430 x 932 logical pixels).
void usePhoneViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1290, 2796);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.reset);
}

/// Pumps frames for a fixed amount of fake time. Using `pump` instead of
/// `pumpAndSettle` keeps the test stable on screens with looping animations
/// (map pulse, equalizer, music visualiser).
Future<void> settle(WidgetTester tester, [int frames = 10]) async {
  for (var i = 0; i < frames; i++) {
    await tester.pump(const Duration(milliseconds: 120));
  }
}

/// An onboarded local profile without any fabricated content.
AppState onboardedState({bool withNotification = false}) {
  final s = buildInitialState();
  s.settings.onboarded = true;
  s.settings.currentUserId = s.me.id;
  s.settings.accountEmail = 'rider@twind.app';
  s.settings.passwordHash = 'test-hash';
  s.settings.passwordSalt = 'test-salt';
  s.me
    ..name = 'Тест Райдер'
    ..username = 'test_rider';
  if (withNotification) {
    s.notifications.add(
      AppNotification(
        id: 'n_test',
        title: 'Добро пожаловать в TWIND',
        body: 'Локальный профиль готов.',
        kind: 'system',
        time: DateTime(2026, 1, 1),
      ),
    );
  }
  return s;
}

class TestHarness {
  TestHarness(this.container, this.ctrl);
  final ProviderContainer container;
  final AppController ctrl;
  AppState get state => container.read(appControllerProvider);
  GoRouterLike get router => GoRouterLike(container);
}

/// Thin wrapper so tests can call `router.go(path)` / `router.push(path)`.
class GoRouterLike {
  GoRouterLike(this.container);
  final ProviderContainer container;
  void go(String location) => container.read(routerProvider).go(location);
  void push(String location) => container.read(routerProvider).push(location);
  void pop() => container.read(routerProvider).pop();
}

Future<void> scrollTo(
  WidgetTester tester,
  Finder target, {
  double delta = 280,
}) async {
  await tester.scrollUntilVisible(
    target,
    delta,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
}

Future<TestHarness> pumpTwind(
  WidgetTester tester, {
  AppState? initial,
  List<Override> overrides = const [],
}) async {
  usePhoneViewport(tester);
  final initialValue = initial ?? buildInitialState();
  final repo = AppRepository(MemoryStorage());
  final ctrl = AppController(repo, initialValue);
  final container = ProviderContainer(
    overrides: [appControllerProvider.overrideWith(() => ctrl), ...overrides],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const RideOnApp()),
  );
  await settle(tester);
  return TestHarness(container, ctrl);
}

/// Scripted location for map tests (no GPS plugin in the test sandbox).
class FakeLocationService extends LocationService {
  FakeLocationService(this.result);

  LocationResult result;
  int locateCalls = 0;
  int locationSettingsOpened = 0;
  int appSettingsOpened = 0;
  final fixes = StreamController<GpsFix>.broadcast();

  @override
  Stream<GpsFix> positionStream() => fixes.stream;

  @override
  Future<LocationResult> locate({
    Duration timeLimit = const Duration(seconds: 8),
  }) async {
    locateCalls++;
    return result;
  }

  @override
  Future<bool> openLocationSettings() async {
    locationSettingsOpened++;
    return true;
  }

  @override
  Future<bool> openAppSettings() async {
    appSettingsOpened++;
    return true;
  }
}

/// Scripted router for map tests (no OSRM network in the test sandbox).
class FakeRoutingService extends RoutingService {
  FakeRoutingService(this.result);

  RouteResult? result;
  int calls = 0;
  List<GeoPoint>? lastWaypoints;

  @override
  Future<RouteResult?> route(List<GeoPoint> waypoints) async {
    calls++;
    lastWaypoints = waypoints;
    return result;
  }
}

void main() {
  testWidgets('map zoom controls invoke zoom in and zoom out', (tester) async {
    var zoomIn = 0;
    var zoomOut = 0;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: MapZoomControls(
      onZoomIn: () => zoomIn++, onZoomOut: () => zoomOut++,
    ))));
    await tester.tap(find.byIcon(Icons.add_rounded));
    await tester.tap(find.byIcon(Icons.remove_rounded));
    expect(zoomIn, 1);
    expect(zoomOut, 1);
  });
  setUp(() => setL10nLanguage('ru'));

  testWidgets('onboarding offers sign up and sign in, with no demo entry', (
    tester,
  ) async {
    final h = await pumpTwind(tester);

    expect(find.byType(OnboardingScreen), findsOneWidget);
    expect(h.state.settings.onboarded, isFalse);
    expect(find.text('Создать аккаунт'), findsOneWidget);
    expect(find.text('Войти'), findsOneWidget);
    // The demo mode was removed from the product.
    expect(find.text('Попробовать без регистрации'), findsNothing);
  });

  testWidgets('sign in opens the local login screen', (tester) async {
    await pumpTwind(tester);
    await tester.tap(find.text('Войти'));
    await settle(tester);
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Вход в TWIND'), findsOneWidget);
  });

  testWidgets('registration creates a local account and opens the feed', (
    tester,
  ) async {
    final h = await pumpTwind(tester);

    await tester.tap(find.text('Создать аккаунт'));
    await settle(tester);
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);

    // Switching between login and register must not bounce back.
    await tester.tap(find.text('Уже есть аккаунт? Войти'));
    await settle(tester);
    expect(find.text('Вход в TWIND'), findsOneWidget);

    await tester.tap(find.text('Нет аккаунта? Создать'));
    await settle(tester);
    expect(find.byType(AuthScreen), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'Тест Райдер');
    await tester.enterText(fields.at(1), 'test_rider');
    await tester.enterText(fields.at(2), 'test@twind.app');
    await tester.enterText(fields.at(3), 'secret12');
    await tester.tap(find.text('Создать аккаунт').last);
    await settle(tester, 16);

    expect(h.state.settings.onboarded, isTrue);
    expect(h.state.settings.hasAccount, isTrue);
    expect(h.state.me.name, 'Тест Райдер');
    expect(h.state.me.username, 'test_rider');
    expect(find.byType(AuthScreen), findsNothing);
    expect(find.byType(OnboardingScreen), findsNothing);
    expect(find.byType(FeedScreen), findsOneWidget);
  });

  testWidgets('auth form survives the soft keyboard and keeps input', (
    tester,
  ) async {
    final h = await pumpTwind(tester);

    await tester.tap(find.text('Создать аккаунт'));
    await settle(tester);
    expect(find.byType(AuthScreen), findsOneWidget);

    final fields = find.byType(TextFormField);
    expect(fields, findsNWidgets(4));
    await tester.enterText(fields.at(0), 'Иван Райдер');
    await tester.enterText(fields.at(1), 'ivan_rider');
    await tester.enterText(fields.at(2), 'ivan@twind.app');
    await tester.enterText(fields.at(3), 'secret12');
    await settle(tester, 2);

    // Simulate a 300 dp soft keyboard pushing the viewport up.
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(OnboardingScreen), findsNothing);
    final email = tester.widget<TextFormField>(fields.at(2));
    expect(email.controller?.text, 'ivan@twind.app');

    // The submit button is reachable by scrolling the form, not pinned under
    // the keyboard or hiding the fields.
    final submit = find.text('Создать аккаунт').last;
    await tester.scrollUntilVisible(
      submit,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(submit);
    await settle(tester, 12);

    expect(h.state.settings.onboarded, isTrue);
    expect(h.state.me.name, 'Иван Райдер');
    expect(find.byType(FeedScreen), findsOneWidget);
    tester.view.resetViewInsets();
  });

  testWidgets('login error is shown inside the form when keyboard is open', (
    tester,
  ) async {
    final s = onboardedState();
    s.settings
      ..onboarded = false
      ..currentUserId = null;
    await pumpTwind(tester, initial: s);

    await tester.tap(find.text('Войти'));
    await settle(tester);
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'rider@twind.app');
    await tester.enterText(fields.at(1), 'wrongpass');
    tester.view.viewInsets = const FakeViewPadding(bottom: 900);
    await settle(tester);

    final submit = find.text('Войти').last;
    await tester.scrollUntilVisible(
      submit,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pump();
    await tester.tap(submit);
    await settle(tester);

    expect(tester.takeException(), isNull);
    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Неверный e-mail или пароль'), findsOneWidget);
    // The typed e-mail is still there — the form was not reset.
    expect(
      tester.widget<TextFormField>(fields.at(0)).controller?.text,
      'rider@twind.app',
    );
    tester.view.resetViewInsets();
  });

  testWidgets('dock keeps three main tabs and moves the rest into the menu', (
    tester,
  ) async {
    final h = await pumpTwind(tester, initial: onboardedState());

    expect(find.byType(FeedScreen), findsOneWidget);
    expect(find.text('TWIND HOME'), findsOneWidget);

    // The dock is intentionally light: three primary tabs + the menu button.
    expect(find.text('HOME'), findsOneWidget);
    expect(find.text('MAPS'), findsOneWidget);
    expect(find.text('RIDE'), findsOneWidget);
    expect(find.text('Меню'), findsOneWidget);
    for (final hidden in [
      'QUEST',
      'VOICE',
      'GARAGE',
      'CREW',
      'CLUBS',
      'PROFILE',
    ]) {
      expect(
        find.text(hidden),
        findsNothing,
        reason: '$hidden should live inside the Меню sheet, not on the dock',
      );
    }

    // Every primary screen is still reachable: three from the dock and the
    // rest from the Меню sheet.
    final screens = <String, Type>{
      'MAPS': MapScreen,
      'RIDE': RideModeScreen,
      'QUEST': QuestsScreen,
      'VOICE': VoiceRoomsScreen,
      'GARAGE': GarageScreen,
      'CREW': WhoRidesScreen,
      'CLUBS': ClubsScreen,
      'PROFILE': ProfileScreen,
      'HOME': FeedScreen,
    };
    for (final entry in screens.entries) {
      if (entry.key == 'HOME' ||
          entry.key == 'MAPS' ||
          entry.key == 'RIDE') {
        await tester.tap(find.text(entry.key));
      } else {
        await tester.tap(find.text('Меню'));
        await settle(tester);
        await tester.tap(find.text(entry.key).last);
      }
      await settle(tester);
      expect(
        find.byType(entry.value),
        findsOneWidget,
        reason: 'Tab ${entry.key} should open ${entry.value}',
      );
      expect(tester.takeException(), isNull, reason: 'Tab ${entry.key}');
    }
    expect(h.state.posts, isEmpty);
  });

  testWidgets('menu sheet stays usable on a narrow 360x640 screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 1920);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    final h = await pumpTwind(tester, initial: onboardedState());
    expect(find.text('Меню'), findsOneWidget);

    await tester.tap(find.text('Меню'));
    await settle(tester);
    expect(find.text('Остальные разделы TWIND'), findsOneWidget);
    for (final label in [
      'QUEST',
      'VOICE',
      'GARAGE',
      'CREW',
      'CLUBS',
      'PROFILE',
    ]) {
      expect(find.text(label), findsOneWidget);
    }

    await tester.tap(find.text('PROFILE'));
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(h.state.posts, isEmpty);
  });

  testWidgets('all secondary routes render with a clean state', (tester) async {
    final h = await pumpTwind(tester, initial: onboardedState());

    final routes = <String, Type>{
      '/feed': FeedScreen,
      '/map': MapScreen,
      '/ride': RideModeScreen,
      '/clubs': ClubsScreen,
      '/profile': ProfileScreen,
      '/compose': ComposePostScreen,
      '/post/nope': PostDetailScreen,
      '/who-rides': WhoRidesScreen,
      '/places': PlacesScreen,
      '/place/nope': PlaceDetailScreen,
      '/routes': RoutesScreen,
      '/routes/create': RouteCreateScreen,
      '/surprise': SurpriseScreen,
      '/route/nope': RouteDetailScreen,
      '/trip/nope': TripDetailScreen,
      '/stats': StatsScreen,
      '/garage': GarageScreen,
      '/bike/nope': BikeDetailScreen,
      '/quests': QuestsScreen,
      '/achievements': AchievementsScreen,
      '/club/nope': ClubDetailScreen,
      '/chats': ChatsScreen,
      '/chat/nope': ChatDetailScreen,
      '/voice': VoiceRoomsScreen,
      '/voice/nope': VoiceRoomScreen,
      '/help': HelpScreen,
      '/help/new': HelpNewScreen,
      '/help/nope': HelpDetailScreen,
      '/assistant': AssistantScreen,
      '/notifications': NotificationsScreen,
      '/settings': SettingsScreen,
      '/settings/privacy': PrivacyScreen,
      '/profile/edit': EditProfileScreen,
      '/user/nope': UserProfileScreen,
      '/user/me': UserProfileScreen,
      '/auth/login': AuthScreen,
      '/auth/register': AuthScreen,
    };

    for (final entry in routes.entries) {
      h.router.go(entry.key);
      await settle(tester);
      expect(
        find.byType(entry.value),
        findsOneWidget,
        reason: 'Route ${entry.key} should build ${entry.value}',
      );
      expect(tester.takeException(), isNull, reason: 'Route ${entry.key}');
    }
  });

  testWidgets('edit profile form validates and saves locally', (tester) async {
    final h = await pumpTwind(tester, initial: onboardedState());
    h.router.go('/profile');
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);

    h.router.push('/profile/edit');
    await settle(tester);
    expect(find.byType(EditProfileScreen), findsOneWidget);

    final nameField = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.hintText == 'Как вас зовут',
    );
    expect(nameField, findsOneWidget);

    // Too short name is rejected.
    await tester.enterText(nameField, 'А');
    final save = find.text('Сохранить изменения');
    await scrollTo(tester, save);
    await tester.tap(save);
    await settle(tester);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(find.text('Имя должно быть не короче 2 символов'), findsOneWidget);
    expect(h.state.me.name, isNot('А'));

    // Valid data is saved and returns to the profile. Reopen the form so it
    // starts scrolled to the top.
    h.router.pop();
    await settle(tester);
    expect(find.byType(ProfileScreen), findsOneWidget);
    h.router.push('/profile/edit');
    await settle(tester);
    expect(find.byType(EditProfileScreen), findsOneWidget);
    expect(nameField, findsOneWidget);

    await tester.enterText(nameField, 'Иван Райдер');
    await scrollTo(tester, save);
    await tester.tap(save);
    await settle(tester);

    expect(h.state.me.name, 'Иван Райдер');
    expect(find.byType(ProfileScreen), findsOneWidget);
    expect(find.textContaining('Иван Райдер'), findsWidgets);
  });

  testWidgets('notifications: mark all as read from the UI', (tester) async {
    final h = await pumpTwind(
      tester,
      initial: onboardedState(withNotification: true),
    );
    expect(h.state.unreadNotifications, 1);

    h.router.go('/notifications');
    await settle(tester);
    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.done_all_rounded).first);
    await settle(tester);

    expect(h.state.unreadNotifications, 0);
    expect(find.text('Всё прочитано'), findsOneWidget);
  });

  testWidgets('privacy: the home point is shown only as a mask', (
    tester,
  ) async {
    final h = await pumpTwind(tester, initial: onboardedState());
    h.ctrl.setHome(const GeoPoint(55.761234, 37.601234), label: 'Мой дом');
    h.router.go('/settings/privacy');
    await settle(tester);
    expect(find.byType(PrivacyScreen), findsOneWidget);
    expect(h.state.settings.hasHome, isTrue);

    expect(h.ctrl.maskedHome(), contains('••'));
    expect(find.text(h.ctrl.maskedHome()), findsOneWidget);
    // Exact coordinates of the home point never appear on the screen.
    expect(find.textContaining('55.761'), findsNothing);
    expect(find.textContaining('37.601'), findsNothing);

    final remove = find.text('Убрать домашний адрес');
    await scrollTo(tester, remove);
    await tester.tap(remove);
    await settle(tester);
    expect(h.state.settings.hasHome, isFalse);
  });

  testWidgets('language switches between Russian and English', (tester) async {
    final h = await pumpTwind(tester, initial: onboardedState());
    h.router.go('/settings');
    await settle(tester);
    expect(find.byType(SettingsScreen), findsOneWidget);
    expect(find.text('Настройки'), findsOneWidget);

    await tester.tap(find.text('English'));
    await settle(tester);

    expect(h.state.settings.language, 'en');
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('English'), findsOneWidget);

    await tester.tap(find.text('Russian'));
    await settle(tester);

    expect(h.state.settings.language, 'ru');
    expect(find.text('Настройки'), findsOneWidget);
    expect(find.text('Русский'), findsOneWidget);
  });

  testWidgets('map: auto-locates, centres on the rider and uses keyless OSM', (
    tester,
  ) async {
    final fix = GeoPoint(59.9343, 30.3351);
    final loc = FakeLocationService(LocationResult.ok(fix));
    final h = await pumpTwind(
      tester,
      initial: onboardedState(),
      overrides: [locationServiceProvider.overrideWithValue(loc)],
    );
    h.router.go('/map');
    await settle(tester);

    // The map asks for the position by itself, without pressing the button.
    expect(loc.locateCalls, greaterThanOrEqualTo(1));
    expect(h.state.me.pos.lat, closeTo(fix.lat, 1e-6));
    expect(h.state.me.pos.lng, closeTo(fix.lng, 1e-6));

    final map = tester.widget<RideMap>(find.byType(RideMap));
    expect(map.vector, isTrue);
    expect(map.userPos?.lat, closeTo(fix.lat, 1e-6));
    expect(map.userPos?.lng, closeTo(fix.lng, 1e-6));
    expect(map.focus?.lat, closeTo(fix.lat, 1e-6));

    final tile = tester.widget<TileLayer>(find.byType(TileLayer));
    expect(tile.urlTemplate, kOsmTileUrl);
    expect(tile.fallbackUrl, kOsmFallbackTileUrl);
    expect(tile.urlTemplate, isNot(contains('cartocdn')));
    expect(find.text('© OpenStreetMap contributors'), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(TileLayer),
        matching: find.byType(ColorFiltered),
      ),
      findsOneWidget,
    );
    expect(
      tester.widget<ColorFiltered>(
        find.ancestor(
          of: find.byType(TileLayer),
          matching: find.byType(ColorFiltered),
        ),
      ).colorFilter,
      kDarkMapFilter,
    );
    expect(
      find.descendant(
        of: find.byType(FlutterMap),
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is ColoredBox &&
              widget.color == const Color(0x33101820),
        ),
      ),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('map shows fresh GPS speed and expires it', (tester) async {
    const pos = GeoPoint(55.75, 37.62);
    final loc = FakeLocationService(const LocationResult.ok(pos));
    addTearDown(loc.fixes.close);
    final h = await pumpTwind(
      tester,
      initial: onboardedState(),
      overrides: [locationServiceProvider.overrideWithValue(loc)],
    );
    h.router.go('/map');
    await settle(tester);
    expect(find.text('Скорость: нет данных GPS'), findsOneWidget);
    loc.fixes.add(const GpsFix(pos: pos, speedKmh: 42));
    await tester.pump();
    expect(find.text('Скорость: 42 км/ч'), findsOneWidget);
    await tester.pump(const Duration(seconds: 16));
    expect(find.text('Скорость: нет данных GPS'), findsOneWidget);
  });

  testWidgets('map reports that traffic data is not connected', (tester) async {
    final h = await pumpTwind(tester, initial: onboardedState());
    h.router.go('/map');
    await settle(tester);
    await tester.tap(find.text('Пробки'));
    await tester.pump();
    expect(find.text('Данные о пробках не подключены'), findsOneWidget);
  });

  testWidgets('map: explains a blocked location and retries after settings', (
    tester,
  ) async {
    final loc = FakeLocationService(
      const LocationResult.failed(LocationFailure.permissionDeniedForever),
    );
    final h = await pumpTwind(
      tester,
      initial: onboardedState(),
      overrides: [locationServiceProvider.overrideWithValue(loc)],
    );
    h.router.go('/map');
    await settle(tester);

    expect(
      find.text(
        'Доступ к геолокации запрещён. Включите его в настройках приложения.',
      ),
      findsOneWidget,
    );
    // Without a real fix the blue dot is not drawn on the default city.
    expect(tester.widget<RideMap>(find.byType(RideMap)).userPos, isNull);
    await tester.tap(find.text('Настройки'));
    await settle(tester);
    expect(loc.appSettingsOpened, 1);

    final fresh = GeoPoint(55.7963, 49.1064);
    loc.result = LocationResult.ok(fresh);
    await tester.tap(find.text('Повторить'));
    await settle(tester);

    expect(h.state.me.pos.lat, closeTo(fresh.lat, 1e-6));
    expect(
      tester.widget<RideMap>(find.byType(RideMap)).userPos?.lat,
      closeTo(fresh.lat, 1e-6),
    );
    expect(
      find.text(
        'Доступ к геолокации запрещён. Включите его в настройках приложения.',
      ),
      findsNothing,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('map: builds a road route, saves it and opens it in RIDE', (
    tester,
  ) async {
    final me = GeoPoint(55.7512, 37.6184);
    final loc = FakeLocationService(LocationResult.ok(me));
    final end = GeoPoint(55.7760, 37.6670);
    final router = FakeRoutingService(
      RouteResult(
        points: [me, const GeoPoint(55.7600, 37.6400), end],
        distanceKm: 12.4,
        durationMin: 24,
        onRoads: true,
      ),
    );
    final h = await pumpTwind(
      tester,
      initial: onboardedState(),
      overrides: [
        locationServiceProvider.overrideWithValue(loc),
        routingServiceProvider.overrideWithValue(router),
      ],
    );
    h.router.go('/map');
    await settle(tester);

    // Enter route mode, start from the real position, tap the map for finish.
    await tester.tap(find.text('Маршрут'));
    await settle(tester);
    expect(find.text('Старт от меня'), findsOneWidget);
    await tester.tap(find.text('Старт от меня'));
    await settle(tester);
    await tester.tapAt(const Offset(215, 470));
    await settle(tester);

    expect(router.calls, 1);
    expect(router.lastWaypoints?.length, 2);
    expect(router.lastWaypoints!.first.lat, closeTo(me.lat, 1e-6));
    expect(router.lastWaypoints!.first.lng, closeTo(me.lng, 1e-6));
    expect(find.text('По дорогам OSRM'), findsOneWidget);
    expect(find.textContaining('км'), findsWidgets);
    expect(find.text('В RIDE'), findsOneWidget);

    await tester.tap(find.text('В RIDE'));
    await settle(tester);

    expect(h.state.routes.where((r) => r.isMine && r.saved), isNotEmpty);
    final created = h.state.routes.firstWhere((r) => r.isMine);
    expect(h.state.activeRouteId, created.id);
    expect(find.byType(RideModeScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('route builder: locates the rider and does not shift the start', (
    tester,
  ) async {
    final fix = GeoPoint(56.8389, 60.6057);
    final loc = FakeLocationService(LocationResult.ok(fix));
    final h = await pumpTwind(
      tester,
      initial: onboardedState(),
      overrides: [locationServiceProvider.overrideWithValue(loc)],
    );
    h.router.go('/routes/create');
    await settle(tester);

    expect(find.byType(RouteCreateScreen), findsOneWidget);
    expect(loc.locateCalls, greaterThanOrEqualTo(1));
    expect(h.state.me.pos.lat, closeTo(fix.lat, 1e-6));
    expect(h.state.me.pos.lng, closeTo(fix.lng, 1e-6));
    expect(find.text('Старт от меня'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
