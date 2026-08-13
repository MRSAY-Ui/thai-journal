import '../datasources/local/hive_local_datasource.dart';
import '../models/folder_model.dart';
import '../models/notebook_model.dart';
import '../models/page_model.dart';

/// Bookshelf persistence (PLAN.md Section 2 - bookshelfProvider).
///
/// All writes go through [HiveLocalDatasource] -> Hive boxes on IndexedDB
/// (web). Folder/notebook/page CRUD used by [BookshelfNotifier] (Phase 2).
class BookshelfRepository {
  BookshelfRepository({HiveLocalDatasource? datasource})
      : _datasource = datasource ?? HiveLocalDatasource();

  final HiveLocalDatasource _datasource;

  // ---------------------------------------------------------------------------
  // Reads
  // ---------------------------------------------------------------------------
  List<FolderModel> loadFolders() => _datasource.getAllFolders();

  List<NotebookModel> loadNotebooks() => _datasource.getAllNotebooks();

  // ---------------------------------------------------------------------------
  // Folders
  // ---------------------------------------------------------------------------
  Future<void> saveFolder(FolderModel folder) => _datasource.putFolder(folder);

  Future<void> deleteFolder(String id) => _datasource.deleteFolder(id);

  // ---------------------------------------------------------------------------
  // Notebooks
  // ---------------------------------------------------------------------------
  Future<void> saveNotebook(NotebookModel notebook) => _datasource.putNotebook(notebook);

  Future<void> deleteNotebook(String id) => _datasource.deleteNotebook(id);

  // ---------------------------------------------------------------------------
  // Pages
  // ---------------------------------------------------------------------------
  Future<void> savePage(PageModel page) => _datasource.putPage(page);

  Future<void> deletePage(String id) => _datasource.deletePage(id);
}
