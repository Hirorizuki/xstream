import 'package:flutter/material.dart';

import 'x_colors.dart';

class AppTheme {
  static const background = XColors.obsidian;
  static const surface = XColors.surfaceCard;
  static const primary = XColors.primaryPurple;
  static const primaryAccent = XColors.accentPurple;
  static const textPrimary = XColors.textPrimary;
  static const textSecondary = XColors.textMuted;
  static const gradient =
      LinearGradient(colors: [XColors.primaryPurple, XColors.logoGradStart]);

  static ThemeData get darkTheme {
    final round = RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14));
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      colorScheme: const ColorScheme.dark(
        primary: primary,
        onPrimary: Colors.white,
        secondary: primaryAccent,
        surface: surface,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700, color: textPrimary),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            shape: round),
      ),
      chipTheme: ChipThemeData(
          backgroundColor: surface,
          selectedColor: primary,
          side: BorderSide.none,
          shape: const StadiumBorder()),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: XColors.voidNight,
        indicatorColor: primary.withValues(alpha: 0.28),
        height: 66,
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: surface,
        contentTextStyle: const TextStyle(color: textPrimary, fontSize: 13),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: XColors.borderMedium),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: XColors.surfaceElevated,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: XColors.borderMedium),
        ),
      ),
      progressIndicatorTheme:
          const ProgressIndicatorThemeData(color: primaryAccent),
    );
  }
}
