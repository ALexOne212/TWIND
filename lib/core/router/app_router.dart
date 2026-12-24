import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/assistant/assistant_screen.dart';
import '../../features/auth/auth_screen.dart';
import '../../features/chats/chat_detail_screen.dart';
import '../../features/chats/chats_screen.dart';
import '../../features/clubs/club_detail_screen.dart';
import '../../features/clubs/clubs_screen.dart';
import '../../features/feed/compose_post_screen.dart';
import '../../features/feed/feed_screen.dart';
import '../../features/feed/post_detail_screen.dart';
import '../../features/garage/bike_detail_screen.dart';
import '../../features/garage/garage_screen.dart';
import '../../features/help/help_detail_screen.dart';
import '../../features/help/help_new_screen.dart';
import '../../features/help/help_screen.dart';
import '../../features/map/map_screen.dart';
import '../../features/meets/who_rides_screen.dart';
import '../../features/music/music_screen.dart';
import '../../features/notifications/notifications_screen.dart';
import '../../features/onboarding/onboarding_screen.dart';
import '../../features/places/place_detail_screen.dart';
import '../../features/places/places_screen.dart';
import '../../features/profile/edit_profile_screen.dart';
import '../../features/profile/profile_screen.dart';
import '../../features/profile/user_profile_screen.dart';
import '../../features/quests/achievements_screen.dart';
import '../../features/quests/quests_screen.dart';
import '../../features/rides/ride_mode_screen.dart';
import '../../features/routes/route_create_screen.dart';
import '../../features/routes/route_detail_screen.dart';
import '../../features/routes/routes_screen.dart';
import '../../features/routes/surprise_screen.dart';
import '../../features/settings/privacy_screen.dart';
import '../../features/settings/settings_screen.dart';
import '../../features/shell/app_shell.dart';
import '../../features/stats/stats_screen.dart';
import '../../features/trips/trip_detail_screen.dart';
import '../../features/voice/voice_room_screen.dart';
import '../../features/voice/voice_rooms_screen.dart';
import '../../state/app_controller.dart';

final _rootNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'root');

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier<int>(0);
  ref.listen(
    appControllerProvider.select((s) => s.settings.onboarded),
    (_, _) => refresh.value++,
  );

  final router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: '/feed',
    refreshListenable: refresh,
    redirect: (context, state) {
      final onboarded = ref.read(appControllerProvider).settings.onboarded;
      final loc = state.matchedLocation;
      final isEntry = loc == '/onboarding' || loc.startsWith('/auth');
      if (!onboarded && !isEntry) return '/onboarding';
      if (onboarded && loc == '/onboarding') return '/feed';
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/auth/login',
        builder: (context, state) => const AuthScreen(),
      ),
      GoRoute(
        path: '/auth/register',
        builder: (context, state) => const AuthScreen(register: true),
      ),

      // Ten primary TWIND screens: HOME · MAPS · RIDE · QUEST · VOICE ·
      // GARAGE · CREW · CLUBS · WAVE · PROFILE. The shell animates switches.
      ShellRoute(
        builder: (context, state, child) => AppShell(
          location: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/feed',
            builder: (context, state) => const FeedScreen(),
          ),
          GoRoute(
            path: '/map',
            builder: (context, state) => const MapScreen(),
          ),
          GoRoute(
            path: '/ride',
            builder: (context, state) => const RideModeScreen(),
          ),
          GoRoute(
            path: '/quests',
            builder: (context, state) => const QuestsScreen(),
          ),
          GoRoute(
            path: '/voice',
            builder: (context, state) => const VoiceRoomsScreen(),
          ),
          GoRoute(
            path: '/garage',
            builder: (context, state) => const GarageScreen(),
          ),
          GoRoute(
            path: '/who-rides',
            builder: (context, state) => const WhoRidesScreen(),
          ),
          GoRoute(
            path: '/clubs',
            builder: (context, state) => const ClubsScreen(),
          ),
          GoRoute(
            path: '/music',
            builder: (context, state) => const MusicScreen(),
          ),
          GoRoute(
            path: '/profile',
            builder: (context, state) => const ProfileScreen(),
          ),
        ],
      ),

      // Feed
      GoRoute(
        path: '/compose',
        builder: (context, state) => const ComposePostScreen(),
      ),
      GoRoute(
        path: '/post/:id',
        builder: (context, state) =>
            PostDetailScreen(postId: state.pathParameters['id']!),
      ),

      // Map & places
      GoRoute(
        path: '/places',
        builder: (context, state) => const PlacesScreen(),
      ),
      GoRoute(
        path: '/place/:id',
        builder: (context, state) =>
            PlaceDetailScreen(placeId: state.pathParameters['id']!),
      ),

      // Routes & generator
      GoRoute(
        path: '/routes',
        builder: (context, state) => const RoutesScreen(),
      ),
      GoRoute(
        path: '/routes/create',
        builder: (context, state) => const RouteCreateScreen(),
      ),
      GoRoute(
        path: '/surprise',
        builder: (context, state) => const SurpriseScreen(),
      ),
      GoRoute(
        path: '/route/:id',
        builder: (context, state) =>
            RouteDetailScreen(routeId: state.pathParameters['id']!),
      ),

      // Trips
      GoRoute(
        path: '/trip/:id',
        builder: (context, state) =>
            TripDetailScreen(tripId: state.pathParameters['id']!),
      ),
      GoRoute(path: '/stats', builder: (context, state) => const StatsScreen()),

      // Garage detail
      GoRoute(
        path: '/bike/:id',
        builder: (context, state) =>
            BikeDetailScreen(bikeId: state.pathParameters['id']!),
      ),

      // Achievements
      GoRoute(
        path: '/achievements',
        builder: (context, state) => const AchievementsScreen(),
      ),

      // Clubs detail
      GoRoute(
        path: '/club/:id',
        builder: (context, state) =>
            ClubDetailScreen(clubId: state.pathParameters['id']!),
      ),

      // Chats & voice room detail
      GoRoute(path: '/chats', builder: (context, state) => const ChatsScreen()),
      GoRoute(
        path: '/chat/:id',
        builder: (context, state) =>
            ChatDetailScreen(chatId: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/voice/:id',
        builder: (context, state) =>
            VoiceRoomScreen(roomId: state.pathParameters['id']!),
      ),

      // Mutual aid (TWIND SOS)
      GoRoute(path: '/help', builder: (context, state) => const HelpScreen()),
      GoRoute(
        path: '/help/new',
        builder: (context, state) => const HelpNewScreen(),
      ),
      GoRoute(
        path: '/help/:id',
        builder: (context, state) =>
            HelpDetailScreen(helpId: state.pathParameters['id']!),
      ),

      // Assistant (TWIND AI)
      GoRoute(
        path: '/assistant',
        builder: (context, state) => const AssistantScreen(),
      ),

      // Notifications, settings, profile
      GoRoute(
        path: '/notifications',
        builder: (context, state) => const NotificationsScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/privacy',
        builder: (context, state) => const PrivacyScreen(),
      ),
      GoRoute(
        path: '/profile/edit',
        builder: (context, state) => const EditProfileScreen(),
      ),
      GoRoute(
        path: '/user/:id',
        builder: (context, state) =>
            UserProfileScreen(riderId: state.pathParameters['id']!),
      ),
    ],
  );

  ref.onDispose(() {
    router.dispose();
    refresh.dispose();
  });
  return router;
});
