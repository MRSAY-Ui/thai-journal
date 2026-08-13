import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/l10n/generated/app_localizations.dart';
import 'core/theme/app_theme.dart';
import 'presentation/features/bookshelf/bookshelf_screen.dart';
import 'presentation/providers/theme_provider.dart';

/// Root application widget (PLAN.md Section 1 - app.dart).
///
/// MaterialApp + Riverpod + theme. The themeModeProvider maps warm/light to
/// the light appearance and dark to dark; the concrete palettes (warm
/// #FDF6E3 etc.) come from [AppThemes].
class ThaiJournalApp extends ConsumerWidget {
  const ThaiJournalApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: '${AppConstants.appName} - ${AppConstants.appNameEn}',
      debugShowCheckedModeBanner: false,
      theme: AppThemes.warm,
      darkTheme: AppThemes.dark,
      themeMode: ref.watch(themeModeProvider),
      locale: AppConstants.thaiLocale,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: const BookshelfScreen(),
    );
  }
}
