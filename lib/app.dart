import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/l10n.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'state/app_controller.dart';
import 'widgets/common.dart';

/// Root widget: dark TWIND theme, router and localization scope.
class RideOnApp extends ConsumerWidget {
  const RideOnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Rebuild the app shell only when something the shell actually renders
    // changes, not on every location/message/place update.
    final appearance = ref.watch(
      appControllerProvider.select(
        (s) => (
          s.settings.language,
          s.settings.glowColor,
          s.settings.glowStrength,
          s.settings.glassOpacity,
          s.settings.reduceEffects,
          s.settings.backgroundTone,
        ),
      ),
    );
    final settings = ref.read(appControllerProvider).settings;
    final lang = appearance.$1;
    setL10nLanguage(lang);
    final router = ref.watch(routerProvider);
    return MaterialApp.router(
      title: 'TWIND',
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(),
      routerConfig: router,
      builder: (context, child) => L10nScope(
        l10n: L10n(lang),
        // Rebuilds the whole route subtree when the language changes so every
        // translated label is refreshed without restarting the app.
        child: TwindAppearance(settings: settings, child: KeyedSubtree(
          key: ValueKey('l10n-$lang'),
          child: DarkStatusBar(child: child ?? const SizedBox.shrink()),
        )),
      ),
    );
  }
}
