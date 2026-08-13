import 'package:hive/hive.dart';

import '../../../core/services/hive_service.dart';
import '../../models/app_settings_model.dart';
import '../../models/folder_model.dart';
import '../../models/notebook_model.dart';
import '../../models/page_model.dart';

/// Thin local datasource over the Hive boxes (PLAN.md Section 1 -
/// datasources/local). Repositories depend on this interface so the UI layer
/// never touches Hive directly.
///
/// Web backing store is IndexedDB via `Hive.initFlutter()` (PLAN.md
/// Section 2). Settings are stored under the fixed key `current`.
class HiveLocalDatasource {
  HiveLocalDatasource();

  // ---------------------------------------------------------------------------
  // Settings
  // ---------------------------------------------------------------------------
  static const String _settingsKey = 'current';

  Future<void> saveSettings(AppSettingsModel settings) =>
      HiveService.settingsBox.put(_settingsKey, settings);

  AppSettingsModel? loadSettings() => HiveService.settingsBox.get(_settingsKey);

  /// Stream of settings changes (theme switches from other tabs etc.).
  Stream<BoxEvent> watchSettings() => HiveService.settingsBox.watch(key: _settingsKey);

  // ---------------------------------------------------------------------------
  // Folders (Phase 2 bookshelf)
  // ---------------------------------------------------------------------------
  List<FolderModel> getAllFolders() => HiveService.folderBox.values.toList();

  Future<void> putFolder(FolderModel folder) => HiveService.folderBox.put(folder.id, folder);

  Future<void> deleteFolder(String id) => HiveService.folderBox.delete(id);

  // ---------------------------------------------------------------------------
  // Notebooks (Phase 2 bookshelf)
  // ---------------------------------------------------------------------------
  List<NotebookModel> getAllNotebooks() => HiveService.notebookBox.values.toList();

  Future<void> putNotebook(NotebookModel notebook) =>
      HiveService.notebookBox.put(notebook.id, notebook);

  Future<void> deleteNotebook(String id) => HiveService.notebookBox.delete(id);

  // ---------------------------------------------------------------------------
  // Pages (Phase 2 creates the first page when a notebook is created)
  // ---------------------------------------------------------------------------
  List<PageModel> getAllPages() => HiveService.pageBox.values.toList();

  Future<void> putPage(PageModel page) => HiveService.pageBox.put(page.id, page);

  Future<void> deletePage(String id) => HiveService.pageBox.delete(id);

  // ---------------------------------------------------------------------------
  // Generic box helpers
  // ---------------------------------------------------------------------------
  Future<void> putAll<T>(Box<T> box, Map<dynamic, T> values) => box.putAll(values);

  Future<void> deleteAll(Box<dynamic> box, Iterable<dynamic> keys) => box.deleteAll(keys);

  Stream<BoxEvent> watch(Box<dynamic> box) => box.watch();
}
