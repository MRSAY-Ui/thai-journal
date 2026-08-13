import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_theme.dart';
import '../../data/models/app_settings_model.dart';
import 'settings_provider.dart';

/// Resolved [ThemeData] for the current settings.
/// Warm mode is the default and is the light appearance (cream #FDF6E3).
final themeProvider = Provider<ThemeData>((ref) {
  final mode = ref.watch(settingsProvider.select((s) => s.mode));
  return AppThemes.buildTheme(mode);
});

/// Material [ThemeMode] mapping: warm & light -> light, dark -> dark.
/// The warm palette is baked into the light [ThemeData] via [themeProvider].
final themeModeProvider = Provider<ThemeMode>((ref) {
  final mode = ref.watch(settingsProvider.select((s) => s.mode));
  return mode == AppThemeMode.dark ? ThemeMode.dark : ThemeMode.light;
});
