import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../data/models/book_cover_model.dart';
import '../../data/models/folder_model.dart';
import '../../data/models/notebook_model.dart';
import '../../data/models/page_model.dart';
import '../../data/models/sticker_instance_model.dart';
import '../../data/repositories/bookshelf_repository.dart';

/// Repository wiring for the bookshelf (PLAN.md Section 2).
final bookshelfRepositoryProvider = Provider<BookshelfRepository>(
  (ref) => BookshelfRepository(),
);

/// Bookshelf state - the folder tree + notebook grid (PLAN.md Section 2:
/// `bookshelfProvider: StateNotifier<FolderModel, NotebookModel>`).
///
/// Everything is derived from the raw [folders] / [notebooks] lists via the
/// getters below, so the grid only rebuilds when the underlying data changes.
class BookshelfState {
  final List<FolderModel> folders;
  final List<NotebookModel> notebooks;

  /// Folder currently being browsed; null = root ("ชั้นหนังสือทั้งหมด").
  final String? currentFolderId;

  final String searchQuery;

  /// Active tag filter, or null for "all".
  final String? activeTag;

  final bool favoritesOnly;

  const BookshelfState({
    this.folders = const <FolderModel>[],
    this.notebooks = const <NotebookModel>[],
    this.currentFolderId,
    this.searchQuery = '',
    this.activeTag,
    this.favoritesOnly = false,
  });

  bool get isSearching => searchQuery.trim().isNotEmpty;

  FolderModel? folderById(String? id) {
    for (final folder in folders) {
      if (folder.id == id) return folder;
    }
    return null;
  }

  NotebookModel? notebookById(String id) {
    for (final notebook in notebooks) {
      if (notebook.id == id) return notebook;
    }
    return null;
  }

  /// Top-level folders (no parent).
  List<FolderModel> get rootFolders => childrenOf(null);

  /// Direct sub-folders of [parentId] (null = root level).
  List<FolderModel> childrenOf(String? parentId) => folders
      .where((f) => f.parentId == parentId)
      .toList(growable: false);

  /// Notebooks whose id is referenced by folder [folderId]; null = notebooks
  /// that do not belong to any folder (root level).
  List<NotebookModel> notebooksIn(String? folderId) {
    final FolderModel? folder = folderById(folderId);
    final Set<String> referenced = <String>{
      for (final FolderModel f in folders) ...f.notebookIds,
    };
    if (folder == null) {
      return notebooks.where((n) => !referenced.contains(n.id)).toList(growable: false);
    }
    final Set<String> ids = folder.notebookIds.toSet();
    return notebooks.where((n) => ids.contains(n.id)).toList(growable: false);
  }

  /// Folder ids from the root down to [currentFolderId] (breadcrumb trail).
  List<String> breadcrumbIds() {
    final List<String> trail = <String>[];
    String? cursor = currentFolderId;
    while (cursor != null) {
      trail.insert(0, cursor);
      final FolderModel? folder = folderById(cursor);
      cursor = folder?.parentId;
      if (trail.length > 64) break; // guard against cycles in corrupt data
    }
    return trail;
  }

  /// All tags used across notebooks, sorted for stable chip order.
  List<String> get allTags {
    final Set<String> tags = <String>{};
    for (final notebook in notebooks) {
      tags.addAll(notebook.tags);
    }
    final List<String> sorted = tags.toList()..sort();
    return sorted;
  }

  /// Folders shown in the content area (search matches everywhere, otherwise
  /// only the children of the current folder).
  List<FolderModel> get visibleFolders {
    if (isSearching) {
      final String q = searchQuery.trim().toLowerCase();
      return folders
          .where((f) => f.nameTh.toLowerCase().contains(q))
          .toList(growable: false);
    }
    return childrenOf(currentFolderId);
  }

  /// Notebooks shown in the grid, after search / folder / tag / favorite
  /// filtering. Rebuilds only the grid, per PLAN.md Section 2.
  List<NotebookModel> get visibleNotebooks {
    List<NotebookModel> result;
    if (isSearching) {
      final String q = searchQuery.trim().toLowerCase();
      result = notebooks
          .where((n) =>
              n.titleTh.toLowerCase().contains(q) ||
              n.tags.any((t) => t.toLowerCase().contains(q)))
          .toList(growable: false);
    } else {
      result = notebooksIn(currentFolderId);
    }
    if (activeTag != null) {
      result = result.where((n) => n.tags.contains(activeTag)).toList(growable: false);
    }
    if (favoritesOnly) {
      result = result.where((n) => n.isFavorite).toList(growable: false);
    }
    return result;
  }

  bool get isEmpty =>
      folders.isEmpty && notebooks.isEmpty && !isSearching && currentFolderId == null;

  BookshelfState copyWith({
    List<FolderModel>? folders,
    List<NotebookModel>? notebooks,
    String? Function()? currentFolderId,
    String? searchQuery,
    String? Function()? activeTag,
    bool? favoritesOnly,
  }) =>
      BookshelfState(
        folders: folders ?? this.folders,
        notebooks: notebooks ?? this.notebooks,
        currentFolderId: currentFolderId != null ? currentFolderId() : this.currentFolderId,
        searchQuery: searchQuery ?? this.searchQuery,
        activeTag: activeTag != null ? activeTag() : this.activeTag,
        favoritesOnly: favoritesOnly ?? this.favoritesOnly,
      );
}

/// Handles nested folder/notebook CRUD, search, tag filtering and favorites.
/// Every mutation persists through [BookshelfRepository] before updating state.
class BookshelfNotifier extends StateNotifier<BookshelfState> {
  BookshelfNotifier(this._repo) : super(const BookshelfState()) {
    _load();
  }

  final BookshelfRepository _repo;
  static const Uuid _uuid = Uuid();

  Future<void> _load() async {
    state = BookshelfState(
      folders: _repo.loadFolders(),
      notebooks: _repo.loadNotebooks(),
    );
  }

  // ---------------------------------------------------------------------------
  // Folders
  // ---------------------------------------------------------------------------
  Future<void> createFolder({
    required String nameTh,
    required int color,
    required String emojiIcon,
    String? parentId,
  }) async {
    final FolderModel folder = FolderModel(
      id: _uuid.v4(),
      nameTh: nameTh,
      parentId: parentId,
      subFolderIds: const <String>[],
      notebookIds: const <String>[],
      color: color,
      emojiIcon: emojiIcon,
    );
    await _repo.saveFolder(folder);

    List<FolderModel> folders = [...state.folders, folder];
    if (parentId != null) {
      final FolderModel? parent = state.folderById(parentId);
      if (parent != null) {
        final FolderModel updated = parent.copyWith(
          subFolderIds: [...parent.subFolderIds, folder.id],
        );
        folders = folders.map((f) => f.id == updated.id ? updated : f).toList();
        await _repo.saveFolder(updated);
      }
    }
    state = state.copyWith(folders: folders);
  }

  Future<void> renameFolder(String id, String nameTh) async {
    final FolderModel? folder = state.folderById(id);
    if (folder == null) return;
    final FolderModel updated = folder.copyWith(nameTh: nameTh);
    await _repo.saveFolder(updated);
    state = state.copyWith(
      folders: state.folders.map((f) => f.id == id ? updated : f).toList(),
    );
  }

  /// Deletes a folder and its whole subtree (sub-folders, notebooks, pages).
  Future<void> deleteFolder(String id) async {
    final Set<String> folderIds = <String>{};
    final Set<String> notebookIds = <String>{};

    void collect(String folderId) {
      if (!folderIds.add(folderId)) return;
      final FolderModel? folder = state.folderById(folderId);
      if (folder == null) return;
      notebookIds.addAll(folder.notebookIds);
      for (final sub in folder.subFolderIds) {
        collect(sub);
      }
    }

    collect(id);

    // Pages of every notebook in the subtree.
    for (final notebookId in notebookIds) {
      final NotebookModel? notebook = state.notebookById(notebookId);
      if (notebook == null) continue;
      for (final pageId in notebook.pageIds) {
        await _repo.deletePage(pageId);
      }
      await _repo.deleteNotebook(notebookId);
    }
    for (final folderId in folderIds) {
      await _repo.deleteFolder(folderId);
    }

    // Detach the deleted subtree from its parent folder.
    final FolderModel? deletedRoot = state.folderById(id);
    List<FolderModel> folders = state.folders
        .where((f) => !folderIds.contains(f.id))
        .toList();
    if (deletedRoot?.parentId != null) {
      final FolderModel? parent = state.folderById(deletedRoot!.parentId);
      if (parent != null) {
        final FolderModel updated = parent.copyWith(
          subFolderIds: parent.subFolderIds.where((s) => !folderIds.contains(s)).toList(),
        );
        folders = folders.map((f) => f.id == updated.id ? updated : f).toList();
        await _repo.saveFolder(updated);
      }
    }

    state = state.copyWith(
      folders: folders,
      notebooks: state.notebooks.where((n) => !notebookIds.contains(n.id)).toList(),
      // If the current folder was deleted, jump back to the root.
      currentFolderId: () =>
          (folderIds.contains(state.currentFolderId) || state.currentFolderId == id)
              ? null
              : state.currentFolderId,
    );
  }

  // ---------------------------------------------------------------------------
  // Notebooks
  // ---------------------------------------------------------------------------
  Future<void> createNotebook({
    required String titleTh,
    required BookCoverModel cover,
    String? folderId,
  }) async {
    final String notebookId = _uuid.v4();
    final String pageId = _uuid.v4();

    final PageModel page = PageModel(
      id: pageId,
      notebookId: notebookId,
      index: 0,
      strokeIds: const <String>[],
      stickerInstances: const <StickerInstanceModel>[],
      paperTemplateId: 'paper_blank',
      backgroundTexture: 'none',
    );
    final NotebookModel notebook = NotebookModel.newNotebook(
      id: notebookId,
      titleTh: titleTh,
      cover: cover,
      firstPageId: pageId,
    );

    await _repo.savePage(page);
    await _repo.saveNotebook(notebook);

    List<FolderModel> folders = state.folders;
    if (folderId != null) {
      final FolderModel? folder = state.folderById(folderId);
      if (folder != null) {
        final FolderModel updated = folder.copyWith(
          notebookIds: [...folder.notebookIds, notebookId],
        );
        folders = folders.map((f) => f.id == updated.id ? updated : f).toList();
        await _repo.saveFolder(updated);
      }
    }

    state = state.copyWith(
      folders: folders,
      notebooks: [...state.notebooks, notebook],
    );
  }

  /// Appends a new empty page to a notebook and returns its id.
  Future<String> addPage(String notebookId) async {
    final NotebookModel? notebook = state.notebookById(notebookId);
    if (notebook == null) return '';
    final String pageId = _uuid.v4();
    final PageModel page = PageModel(
      id: pageId,
      notebookId: notebookId,
      index: notebook.pageIds.length,
      strokeIds: const <String>[],
      stickerInstances: const <StickerInstanceModel>[],
      paperTemplateId: 'paper_blank',
      backgroundTexture: 'none',
    );
    await _repo.savePage(page);
    final NotebookModel updated = notebook.copyWith(
      pageIds: <String>[...notebook.pageIds, pageId],
    );
    await _repo.saveNotebook(updated);
    state = state.copyWith(
      notebooks: state.notebooks.map((n) => n.id == notebookId ? updated : n).toList(),
    );
    return pageId;
  }

  Future<void> renameNotebook(String id, String titleTh) async {
    final NotebookModel? notebook = state.notebookById(id);
    if (notebook == null) return;
    final NotebookModel updated = notebook.copyWith(titleTh: titleTh);
    await _repo.saveNotebook(updated);
    state = state.copyWith(
      notebooks: state.notebooks.map((n) => n.id == id ? updated : n).toList(),
    );
  }

  Future<void> deleteNotebook(String id) async {
    final NotebookModel? notebook = state.notebookById(id);
    if (notebook == null) return;

    for (final pageId in notebook.pageIds) {
      await _repo.deletePage(pageId);
    }
    await _repo.deleteNotebook(id);

    // Remove the id from whichever folder referenced it.
    List<FolderModel> folders = state.folders;
    for (final FolderModel folder in state.folders) {
      if (folder.notebookIds.contains(id)) {
        final FolderModel updated = folder.copyWith(
          notebookIds: folder.notebookIds.where((n) => n != id).toList(),
        );
        folders = folders.map((f) => f.id == updated.id ? updated : f).toList();
        await _repo.saveFolder(updated);
      }
    }

    state = state.copyWith(
      folders: folders,
      notebooks: state.notebooks.where((n) => n.id != id).toList(),
    );
  }

  Future<void> toggleFavorite(String id) async {
    final NotebookModel? notebook = state.notebookById(id);
    if (notebook == null) return;
    final NotebookModel updated = notebook.copyWith(isFavorite: !notebook.isFavorite);
    await _repo.saveNotebook(updated);
    state = state.copyWith(
      notebooks: state.notebooks.map((n) => n.id == id ? updated : n).toList(),
    );
  }

  Future<void> updateCover(String id, BookCoverModel cover) async {
    final NotebookModel? notebook = state.notebookById(id);
    if (notebook == null) return;
    final NotebookModel updated = notebook.copyWith(cover: cover);
    await _repo.saveNotebook(updated);
    state = state.copyWith(
      notebooks: state.notebooks.map((n) => n.id == id ? updated : n).toList(),
    );
  }

  Future<void> addTag(String id, String tag) async {
    final String trimmed = tag.trim();
    if (trimmed.isEmpty) return;
    final NotebookModel? notebook = state.notebookById(id);
    if (notebook == null || notebook.tags.contains(trimmed)) return;
    final NotebookModel updated = notebook.copyWith(tags: [...notebook.tags, trimmed]);
    await _repo.saveNotebook(updated);
    state = state.copyWith(
      notebooks: state.notebooks.map((n) => n.id == id ? updated : n).toList(),
    );
  }

  Future<void> removeTag(String id, String tag) async {
    final NotebookModel? notebook = state.notebookById(id);
    if (notebook == null) return;
    final NotebookModel updated =
        notebook.copyWith(tags: notebook.tags.where((t) => t != tag).toList());
    await _repo.saveNotebook(updated);
    state = state.copyWith(
      notebooks: state.notebooks.map((n) => n.id == id ? updated : n).toList(),
    );
  }

  // ---------------------------------------------------------------------------
  // Navigation & filters
  // ---------------------------------------------------------------------------
  void openFolder(String? id) {
    state = state.copyWith(
      currentFolderId: () => id,
      searchQuery: '',
    );
  }

  void goHome() => openFolder(null);

  void setSearch(String query) {
    state = state.copyWith(searchQuery: query);
  }

  void setActiveTag(String? tag) {
    state = state.copyWith(activeTag: () => tag);
  }

  void toggleFavoritesOnly() {
    state = state.copyWith(favoritesOnly: !state.favoritesOnly);
  }
}

/// Bookshelf state management (PLAN.md Section 2: `bookshelfProvider` =
/// `StateNotifier<FolderModel, NotebookModel>`). Handles nested folder CRUD,
/// search, tag filtering and favorites; all mutations persist through
/// [BookshelfRepository] -> Hive (IndexedDB on web).
final bookshelfProvider =
    StateNotifierProvider<BookshelfNotifier, BookshelfState>((ref) {
  final repo = ref.watch(bookshelfRepositoryProvider);
  return BookshelfNotifier(repo);
});
