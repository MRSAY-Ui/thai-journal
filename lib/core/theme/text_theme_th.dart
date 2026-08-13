import 'package:flutter/material.dart';

import '../constants/app_constants.dart';

/// Thai-optimized [TextTheme] (PLAN.md Section 1 - text_theme_th.dart).
///
/// Thai script needs taller line spacing than Latin text (tonal marks like
/// ี ้ ๊ ๋ and vowels เ แ โ ใ ไ occupy the ascender band). Every style's line
/// height is multiplied by ~1.4x per the blueprint, and negative letter
/// spacing is removed (Thai has no inter-letter tracking to tighten).
class ThaiTextTheme {
  ThaiTextTheme._();

  /// Builds a [TextTheme] from [base] (or Material defaults) with Thai
  /// line-heights applied and [AppConstants.defaultFontFamily] as the family.
  static TextTheme build([TextTheme? base]) {
    final b = base ?? ThemeData.light().textTheme;

    TextStyle th(TextStyle? style) {
      final s = style ?? const TextStyle();
      return s.copyWith(
        fontFamily: AppConstants.defaultFontFamily,
        // 1.4x Thai line-height multiplier (PLAN.md Section 1).
        height: (s.height ?? 1.0) * 1.4,
        letterSpacing: 0,
      );
    }

    return TextTheme(
      displayLarge: th(b.displayLarge),
      displayMedium: th(b.displayMedium),
      displaySmall: th(b.displaySmall),
      headlineLarge: th(b.headlineLarge),
      headlineMedium: th(b.headlineMedium),
      headlineSmall: th(b.headlineSmall),
      titleLarge: th(b.titleLarge),
      titleMedium: th(b.titleMedium),
      titleSmall: th(b.titleSmall),
      bodyLarge: th(b.bodyLarge),
      bodyMedium: th(b.bodyMedium),
      bodySmall: th(b.bodySmall),
      labelLarge: th(b.labelLarge),
      labelMedium: th(b.labelMedium),
      labelSmall: th(b.labelSmall),
    );
  }
}
