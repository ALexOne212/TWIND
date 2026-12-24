import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models.dart';

Color appearanceAccent(String name) => switch (name) {
  'green' => AppColors.green,
  'blue' => AppColors.info,
  'purple' => AppColors.purple,
  _ => AppColors.orange,
};

class TwindAppearance extends InheritedWidget {
  const TwindAppearance({super.key, required this.settings, required super.child});
  final Settings settings;
  static Settings? maybeOf(BuildContext context) => context.dependOnInheritedWidgetOfExactType<TwindAppearance>()?.settings;
  @override
  bool updateShouldNotify(TwindAppearance oldWidget) => true;
}

/// TWIND design tokens.
class AppColors {
  static const Color bg = Color(0xFF0B0C10);
  static const Color bgSoft = Color(0xFF0F1117);
  static const Color card = Color(0xFF17191F);
  static const Color cardHi = Color(0xFF1E2129);
  static const Color cardHi2 = Color(0xFF262A34);
  static const Color stroke = Color(0xFF232731);
  static const Color strokeStrong = Color(0xFF353A46);
  static const Color orange = Color(0xFFFF5B20);
  static const Color orangeLight = Color(0xFFFF8E63);
  static const Color green = Color(0xFF49E5A5);
  static const Color purple = Color(0xFFB398FF);
  static const Color text = Color(0xFFF5F6F8);
  static const Color textDim = Color(0xFF9AA0AE);
  static const Color textFaint = Color(0xFF6B7180);
  static const Color danger = Color(0xFFFF4D5E);
  static const Color warning = Color(0xFFFFC24B);
  static const Color info = Color(0xFF5AB8FF);

  static const LinearGradient orangeGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFFFF672B), Color(0xFFFF5B20)],
  );

  static const LinearGradient greenGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF6BF2BC), Color(0xFF2BBE84)],
  );

  static const LinearGradient purpleGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFC7B3FF), Color(0xFF8E6BFF)],
  );

  static const LinearGradient coverScrim = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Color(0x000B0C10),
      Color(0x1A0B0C10),
      Color(0xCC0B0C10),
      Color(0xF20B0C10),
    ],
    stops: [0.0, 0.42, 0.82, 1.0],
  );

  static Color withAlpha(Color c, double a) => c.withValues(alpha: a);
}

class AppFonts {
  static const String display = 'Unbounded';
  static const String body = 'Manrope';
  static const String mono = 'JetBrainsMono';
}

/// Typography helpers. Unbounded for display, Manrope for text, JetBrains Mono for data.
class AppText {
  static TextStyle display(
    double size, {
    FontWeight weight = FontWeight.w700,
    Color color = AppColors.text,
    double height = 1.15,
    double letterSpacing = -0.4,
  }) => TextStyle(
    fontFamily: AppFonts.display,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle body(
    double size, {
    FontWeight weight = FontWeight.w500,
    Color color = AppColors.text,
    double height = 1.4,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: AppFonts.body,
    fontSize: size,
    fontWeight: weight,
    color: color,
    height: height,
    letterSpacing: letterSpacing,
  );

  static TextStyle mono(
    double size, {
    FontWeight weight = FontWeight.w600,
    Color color = AppColors.text,
    double? letterSpacing,
  }) => TextStyle(
    fontFamily: AppFonts.mono,
    fontSize: size,
    fontWeight: weight,
    color: color,
    letterSpacing: letterSpacing,
  );
}

ThemeData buildAppTheme() {
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    fontFamily: AppFonts.body,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.orange,
      onPrimary: Colors.white,
      secondary: AppColors.green,
      onSecondary: AppColors.bg,
      tertiary: AppColors.purple,
      surface: AppColors.card,
      onSurface: AppColors.text,
      error: AppColors.danger,
      onError: Colors.white,
    ),
  );

  OutlineInputBorder outline(Color color, [double width = 1]) =>
      OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: color, width: width),
      );

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    canvasColor: AppColors.bg,
    dividerColor: AppColors.stroke,
    splashColor: AppColors.orange.withValues(alpha: 0.08),
    highlightColor: Colors.transparent,
    textTheme: base.textTheme
        .apply(
          bodyColor: AppColors.text,
          displayColor: AppColors.text,
          fontFamily: AppFonts.body,
        )
        .copyWith(
          bodyLarge: AppText.body(16),
          bodyMedium: AppText.body(14),
          bodySmall: AppText.body(12, color: AppColors.textDim),
          titleMedium: AppText.body(16, weight: FontWeight.w700),
          titleSmall: AppText.body(14, weight: FontWeight.w700),
          labelLarge: AppText.body(14, weight: FontWeight.w700),
        ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      iconTheme: const IconThemeData(color: AppColors.text),
      titleTextStyle: AppText.display(18),
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
        systemNavigationBarColor: AppColors.bg,
        systemNavigationBarIconBrightness: Brightness.light,
      ),
    ),
    iconTheme: const IconThemeData(color: AppColors.text, size: 22),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.cardHi2,
      elevation: 0,
      behavior: SnackBarBehavior.floating,
      insetPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      contentTextStyle: AppText.body(14, weight: FontWeight.w600),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: AppColors.stroke),
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Colors.transparent,
      modalBackgroundColor: Colors.transparent,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(26),
        side: const BorderSide(color: AppColors.stroke),
      ),
      titleTextStyle: AppText.display(18),
      contentTextStyle: AppText.body(14, color: AppColors.textDim),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? Colors.white
            : AppColors.textDim,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected)
            ? AppColors.orange
            : AppColors.cardHi2,
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: AppColors.orange,
      inactiveTrackColor: AppColors.cardHi2,
      thumbColor: Colors.white,
      overlayColor: AppColors.orange.withValues(alpha: 0.15),
      trackHeight: 4,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
    ),
    progressIndicatorTheme: const ProgressIndicatorThemeData(
      color: AppColors.orange,
      linearTrackColor: AppColors.cardHi2,
      circularTrackColor: AppColors.cardHi2,
    ),
    tabBarTheme: TabBarThemeData(
      labelColor: AppColors.text,
      unselectedLabelColor: AppColors.textDim,
      labelStyle: AppText.body(14, weight: FontWeight.w700),
      unselectedLabelStyle: AppText.body(14, weight: FontWeight.w600),
      indicatorColor: AppColors.orange,
      indicatorSize: TabBarIndicatorSize.label,
      dividerColor: Colors.transparent,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        minimumSize: const Size(0, 52),
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
        textStyle: AppText.body(15, weight: FontWeight.w800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        elevation: 0,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: AppColors.orange,
        textStyle: AppText.body(14, weight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        minimumSize: const Size(0, 50),
        side: const BorderSide(color: AppColors.strokeStrong),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        textStyle: AppText.body(14, weight: FontWeight.w700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      hintStyle: AppText.body(
        15,
        color: AppColors.textFaint,
        weight: FontWeight.w500,
      ),
      labelStyle: AppText.body(
        14,
        color: AppColors.textDim,
        weight: FontWeight.w600,
      ),
      prefixIconColor: AppColors.textDim,
      suffixIconColor: AppColors.textDim,
      contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      border: outline(AppColors.stroke),
      enabledBorder: outline(AppColors.stroke),
      focusedBorder: outline(AppColors.orange, 1.3),
      errorBorder: outline(AppColors.danger),
      focusedErrorBorder: outline(AppColors.danger, 1.3),
      errorStyle: AppText.body(
        12,
        color: AppColors.danger,
        weight: FontWeight.w600,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.card,
      selectedColor: AppColors.orange,
      side: const BorderSide(color: AppColors.stroke),
      shape: const StadiumBorder(),
      labelStyle: AppText.body(
        13,
        weight: FontWeight.w600,
        color: AppColors.text,
      ),
      secondaryLabelStyle: AppText.body(
        13,
        weight: FontWeight.w700,
        color: Colors.white,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.iOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.macOS: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.linux: FadeForwardsPageTransitionsBuilder(),
        TargetPlatform.windows: FadeForwardsPageTransitionsBuilder(),
      },
    ),
  );
}
