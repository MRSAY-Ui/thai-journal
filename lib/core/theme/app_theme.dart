import 'package:flutter/material.dart';

import '../../data/models/app_settings_model.dart';
import '../constants/app_constants.dart';
import 'text_theme_th.dart';

/// The three app themes (PLAN.md Section 1 - app_theme.dart):
///
/// - **Warm** (default): cream canvas `#FDF6E3`, terracotta accent.
/// - **Light**: white canvas, calm blue accent.
/// - **Dark**: near-black canvas `#1C1C1E`, amber accent.
class AppThemes {
  AppThemes._();

  static ThemeData get warm => buildTheme(AppThemeMode.warm);
  static ThemeData get light => buildTheme(AppThemeMode.light);
  static ThemeData get dark => buildTheme(AppThemeMode.dark);

  static ThemeData buildTheme(AppThemeMode mode) {
    final bool isDark = mode == AppThemeMode.dark;
    final Color canvas = switch (mode) {
      AppThemeMode.warm => AppConstants.warmCanvas,
      AppThemeMode.light => AppConstants.lightCanvas,
      AppThemeMode.dark => AppConstants.darkCanvas,
    };
    final Color seed = switch (mode) {
      AppThemeMode.warm => const Color(0xFFE07A5F), // terracotta on cream
      AppThemeMode.light => const Color(0xFF3D5A80), // calm blue on white
      AppThemeMode.dark => const Color(0xFFF2CC8F), // soft amber on near-black
    };

    final ColorScheme scheme = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: isDark ? Brightness.dark : Brightness.light,
    ).copyWith(surface: canvas);

    final TextTheme textTheme = ThaiTextTheme.build();

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: canvas,
      fontFamily: AppConstants.defaultFontFamily,
      textTheme: textTheme,
      splashFactory: InkSparkle.splashFactory,
      appBarTheme: AppBarTheme(
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        backgroundColor: canvas,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF2C2C2E) : Colors.white.withValues(alpha: 0.85),
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: 0.5),
        thickness: 1,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: BoxDecoration(
          color: scheme.inverseSurface,
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }
}
