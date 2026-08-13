import '../datasources/local/hive_local_datasource.dart';
import '../models/app_settings_model.dart';

/// Settings persistence (PLAN.md Section 2 - settingsProvider).
///
/// The single repository implemented in Phase 1; notebook/folder/page
/// repositories follow the same pattern in Phase 2.
class SettingsRepository {
  SettingsRepository({HiveLocalDatasource? datasource})
      : _datasource = datasource ?? HiveLocalDatasource();

  final HiveLocalDatasource _datasource;

  /// Loads persisted settings, falling back to the warm-mode defaults
  /// (theme `warm` #FDF6E3, Sarabun, ballpoint, haptics on, Thai, พ.ศ.).
  Future<AppSettingsModel> load() async =>
      _datasource.loadSettings() ?? AppSettingsModel.defaults();

  Future<void> save(AppSettingsModel settings) => _datasource.saveSettings(settings);
}
