import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:rideon/app.dart';
import 'package:rideon/core/l10n/l10n.dart';
import 'package:rideon/core/router/app_router.dart';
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
import 'package:rideon/features/music/music_screen.dart';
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

Future<TestHarness> pumpTwind(WidgetTester tester, {AppState? initial}) async {
  usePhoneViewport(tester);
  final initialValue = initial ?? buildInitialState();
  final repo = AppRepository(MemoryStorage());
  final ctrl = AppController(repo, initialValue);
  final container = ProviderContainer(
    overrides: [appControllerProvider.overrideWith(() => ctrl)],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(container: container, child: const RideOnApp()),
  );
  await settle(tester);
  return TestHarness(container, ctrl);
}

void main() {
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

  testWidgets('ten main screens switch smoothly', (tester) async {
    final h = await pumpTwind(tester, initial: onboardedState());

    expect(find.byType(FeedScreen), findsOneWidget);
    expect(find.text('TWIND HOME'), findsOneWidget);

    // Every primary screen is reachable from the dock and rendered in the shell.
    final screens = <String, Type>{
      'MAPS': MapScreen,
      'RIDE': RideModeScreen,
      'QUEST': QuestsScreen,
      'VOICE': VoiceRoomsScreen,
      'GARAGE': GarageScreen,
      'CREW': WhoRidesScreen,
      'CLUBS': ClubsScreen,
      'WAVE': MusicScreen,
      'PROFILE': ProfileScreen,
      'HOME': FeedScreen,
    };
    for (final entry in screens.entries) {
      await tester.tap(find.text(entry.key).last);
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
      '/music': MusicScreen,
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
}
