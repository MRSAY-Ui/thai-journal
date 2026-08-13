import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/app_settings_model.dart';
import '../../data/repositories/settings_repository.dart';

/// Repository wiring (PLAN.md Section 2 - all providers persist via
/// hive_service -> IndexedDB).
final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(),
);

/// Settings state - loads persisted [AppSettingsModel] on startup and writes
/// every mutation back through [SettingsRepository].
///
/// PLAN.md Section 2: `settingsProvider: AppSettingsModel persistence.`
final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettingsModel>((ref) {
  final repo = ref.watch(settingsRepositoryProvider);
  return SettingsNotifier(repo);
});

class SettingsNotifier extends StateNotifier<AppSettingsModel> {
  SettingsNotifier(this._repo) : super(AppSettingsModel.defaults()) {
    _load();
  }

  final SettingsRepository _repo;

  Future<void> _load() async {
    state = await _repo.load();
  }

  Future<void> save(AppSettingsModel next) async {
    state = next;
    await _repo.save(next);
  }

  Future<void> setThemeMode(AppThemeMode mode) => save(state.copyWith(themeMode: mode.wire));

  Future<void> setFontFamily(String family) => save(state.copyWith(fontFamily: family));

  Future<void> setDefaultPenType(String penType) =>
      save(state.copyWith(defaultPenType: penType));

  Future<void> setHapticsEnabled(bool enabled) =>
      save(state.copyWith(hapticsEnabled: enabled));

  Future<void> setBuddhistEraEnabled(bool enabled) =>
      save(state.copyWith(buddhistEraEnabled: enabled));
}
