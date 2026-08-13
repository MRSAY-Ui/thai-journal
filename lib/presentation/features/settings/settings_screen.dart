import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/services/backup_service.dart';
import '../../../data/models/app_settings_model.dart';
import '../../../data/models/stroke_model.dart';
import '../../providers/settings_provider.dart';

/// Phase 7 settings screen: theme (Warm/Dark/Light), Thai font family,
/// default pen, haptics, Buddhist Era dates, and one-tap zip backup/restore.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: <Widget>[
          _SectionHeader(l10n.settingsAppearance),
          // ---- Theme ----------------------------------------------------------
          _Tile(
            icon: Icons.palette_outlined,
            title: l10n.theme,
            child: SegmentedButton<AppThemeMode>(
              segments: <ButtonSegment<AppThemeMode>>[
                ButtonSegment<AppThemeMode>(
                  value: AppThemeMode.warm,
                  label: Text(l10n.themeWarm),
                  icon: const Icon(Icons.wb_sunny_outlined, size: 16),
                ),
                ButtonSegment<AppThemeMode>(
                  value: AppThemeMode.light,
                  label: Text(l10n.themeLight),
                  icon: const Icon(Icons.light_mode_outlined, size: 16),
                ),
                ButtonSegment<AppThemeMode>(
                  value: AppThemeMode.dark,
                  label: Text(l10n.themeDark),
                  icon: const Icon(Icons.dark_mode_outlined, size: 16),
                ),
              ],
              selected: <AppThemeMode>{settings.mode},
              onSelectionChanged: (selection) =>
                  notifier.setThemeMode(selection.first),
            ),
          ),
          // ---- Font family -----------------------------------------------------
          _Tile(
            icon: Icons.font_download_outlined,
            title: l10n.fontFamily,
            child: DropdownButtonFormField<String>(
              initialValue: settings.fontFamily,
              decoration: const InputDecoration(border: InputBorder.none),
              items: <DropdownMenuItem<String>>[
                for (final family in AppConstants.fontFamilyOptions)
                  DropdownMenuItem<String>(
                    value: family,
                    child: Text(_fontLabel(family, l10n)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) notifier.setFontFamily(value);
              },
            ),
          ),
          // ---- Default pen -----------------------------------------------------
          _Tile(
            icon: Icons.edit_outlined,
            title: l10n.defaultPen,
            child: DropdownButtonFormField<String>(
              initialValue: settings.defaultPenType,
              decoration: const InputDecoration(border: InputBorder.none),
              items: <DropdownMenuItem<String>>[
                for (final pen in PenType.values)
                  DropdownMenuItem<String>(
                    value: pen.wire,
                    child: Text(_penLabel(pen, l10n)),
                  ),
              ],
              onChanged: (value) {
                if (value != null) notifier.setDefaultPenType(value);
              },
            ),
          ),
          // ---- Toggles ---------------------------------------------------------
          SwitchListTile(
            secondary: const Icon(Icons.vibration),
            title: Text(l10n.haptics),
            value: settings.hapticsEnabled,
            onChanged: notifier.setHapticsEnabled,
          ),
          SwitchListTile(
            secondary: const Icon(Icons.calendar_month_outlined),
            title: Text(l10n.buddhistEra),
            subtitle: Text('พ.ศ. = ค.ศ. + 543'),
            value: settings.buddhistEraEnabled,
            onChanged: notifier.setBuddhistEraEnabled,
          ),
          const Divider(),
          _SectionHeader(l10n.dataStorage),
          // ---- Backup ----------------------------------------------------------
          ListTile(
            leading: const Icon(Icons.file_download_outlined),
            title: Text(l10n.exportBackup),
            subtitle: Text(l10n.backupHint),
            onTap: () async {
              try {
                await BackupService.exportAndDownload();
                if (context.mounted) _toast(context, l10n.backupSuccess);
              } catch (_) {
                if (context.mounted) _toast(context, l10n.backupFailed);
              }
            },
          ),
          ListTile(
            leading: const Icon(Icons.file_upload_outlined),
            title: Text(l10n.importBackup),
            onTap: () async {
              try {
                final int count = await BackupService.importAndRestore();
                if (count > 0 && context.mounted) {
                  _toast(context, l10n.restoreSuccess);
                }
              } catch (_) {
                if (context.mounted) _toast(context, l10n.restoreFailed);
              }
            },
          ),
          const Divider(),
          // ---- About -----------------------------------------------------------
          _SectionHeader(l10n.about),
          ListTile(
            leading: const Icon(Icons.info_outline),
            title: Text('${AppConstants.appName} - ${AppConstants.appNameEn}'),
            subtitle: Text('${l10n.version} ${AppConstants.appVersion}'),
          ),
        ],
      ),
    );
  }

  static void _toast(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  static String _fontLabel(String family, AppLocalizations l10n) {
    switch (family) {
      case AppConstants.fontSarabun:
        return l10n.fontSarabun;
      case AppConstants.fontMali:
        return l10n.fontMali;
      case AppConstants.fontItim:
        return l10n.fontItim;
      case AppConstants.fontCharm:
        return l10n.fontCharm;
      default:
        return family;
    }
  }

  static String _penLabel(PenType pen, AppLocalizations l10n) {
    switch (pen) {
      case PenType.ballpoint:
        return l10n.ballpoint;
      case PenType.fountain:
        return l10n.fountain;
      case PenType.brushCalligraphy:
        return l10n.brushCalligraphy;
      case PenType.neonGlow:
        return l10n.neonGlow;
      case PenType.pencil:
        return l10n.pencil;
      case PenType.highlighter:
        return l10n.highlighter;
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Text(
        text,
        style: Theme.of(context).textTheme.titleSmall?.copyWith(
              color: Theme.of(context).colorScheme.primary,
              fontWeight: FontWeight.w600,
            ),
      ),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      subtitle: child,
    );
  }
}
