import 'package:flutter/material.dart';

/// Global application constants (PLAN.md Section 1 - lib/core/constants).
///
/// Thai font strategy (PLAN.md Section 3): Mali / Itim / Charm / Sarabun are
/// bundled as offline assets (pubspec `fonts:` section, assets/fonts/) and
/// never loaded from the Google Fonts CDN at runtime (offline-first PWA).
/// These family-name strings select the bundled families.
class AppConstants {
  AppConstants._();

  // ---------------------------------------------------------------------------
  // App identity
  // ---------------------------------------------------------------------------
  static const String appName = 'บันทึกใจ';
  static const String appNameEn = 'Thai Journal';
  static const String appVersion = '1.0.0';
  static const String defaultLocale = 'th';
  static const Locale thaiLocale = Locale('th', 'TH');

  // ---------------------------------------------------------------------------
  // Thai font stack (offline-bundled in Phase 7)
  // ---------------------------------------------------------------------------
  static const String fontSarabun = 'Sarabun'; // body
  static const String fontMali = 'Mali'; // display / book titles
  static const String fontItim = 'Itim'; // handwriting
  static const String fontCharm = 'Charm'; // decorative / calligraphy
  static const String defaultFontFamily = fontSarabun;

  /// Selectable font families in Settings (Phase 2+).
  static const List<String> fontFamilyOptions = <String>[
    fontSarabun,
    fontMali,
    fontItim,
    fontCharm,
  ];

  // ---------------------------------------------------------------------------
  // Signature canvases (PLAN.md Sections 2 & 3)
  // ---------------------------------------------------------------------------
  /// Warm cream - default theme canvas.
  static const Color warmCanvas = Color(0xFFFDF6E3);

  /// Warm theme chrome (manifest theme_color).
  static const Color warmChrome = Color(0xFFF5EFE6);

  /// Dark theme canvas (PLAN.md Section 1 - app_theme.dart).
  static const Color darkCanvas = Color(0xFF1C1C1E);

  /// Light theme canvas.
  static const Color lightCanvas = Color(0xFFFFFFFF);

  // ---------------------------------------------------------------------------
  // Interaction / layout tokens
  // ---------------------------------------------------------------------------
  /// Minimum touch target (44pt, DESIGN.md touch targets / PLAN.md Phase 3).
  static const double touchTarget = 44.0;

  /// Curved pill toolbar radius (PLAN.md Phase 3: 64px vertical, 28px radius).
  static const double curvedPillToolbarRadius = 28.0;

  /// Multi-tab top bar height (PLAN.md Phase 5: 40px).
  static const double multiTabBarHeight = 40.0;

  /// Book cover shadow (PLAN.md Phase 2: 0 8px 24px).
  static const List<BoxShadow> bookCoverShadow = <BoxShadow>[
    BoxShadow(
      color: Color(0x14000000),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
  ];

  /// Page-flip animation duration (PLAN.md Phase 4: 350ms cubic(0.32,0.72,0,1)).
  static const Duration pageFlipDuration = Duration(milliseconds: 350);

  /// Hold-to-snap delay for the shape engine (PLAN.md Phase 5: hold 500ms).
  static const Duration shapeSnapHoldDuration = Duration(milliseconds: 500);

  // ---------------------------------------------------------------------------
  // Hive box names (single source of truth, PLAN.md Section 2)
  // ---------------------------------------------------------------------------
  static const String boxFolders = 'folders';
  static const String boxNotebooks = 'notebooks';
  static const String boxCovers = 'covers';
  static const String boxTabSessions = 'tab_sessions';
  static const String boxPages = 'pages';
  static const String boxStrokes = 'strokes';
  static const String boxPapers = 'papers';
  static const String boxMoods = 'moods';
  static const String boxSettings = 'settings';
  static const String boxAudioEntries = 'audio_entries';
  static const String boxStickers = 'stickers';
}
