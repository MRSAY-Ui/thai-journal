import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../data/models/folder_model.dart';
import '../../../data/models/notebook_model.dart';
import '../../providers/bookshelf_provider.dart';
import '../../providers/tab_session_provider.dart';
import '../journal/mood_screen.dart';
import '../settings/settings_screen.dart';
import '../workspace/workspace_screen.dart';
import 'widgets/bookshelf_dialogs.dart';
import 'widgets/folder_widgets.dart';
import 'widgets/notebook_grid.dart';

/// Bookshelf home screen (PLAN.md Phase 2 - CollaNote Bookshelf 3D).
///
/// Folder tree + 2-column notebook grid with 3D covers, driven by
/// [bookshelfProvider]. Supports nested folders, tagging, favorites, search.
class BookshelfScreen extends ConsumerStatefulWidget {
  const BookshelfScreen({super.key});

  @override
  ConsumerState<BookshelfScreen> createState() => _BookshelfScreenState();
}

class _BookshelfScreenState extends ConsumerState<BookshelfScreen> {
  final TextEditingController _searchController = TextEditingController();
  bool _searchActive = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(bookshelfProvider);
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('📔', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 8),
            Text(l10n.appTitle),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(_searchActive ? Icons.close : Icons.search),
            tooltip: _searchActive ? l10n.close : l10n.search,
            onPressed: _toggleSearch,
          ),
          IconButton(
            icon: Icon(
              state.favoritesOnly ? Icons.star_rounded : Icons.star_outline_rounded,
              color: state.favoritesOnly ? Colors.amber.shade600 : null,
            ),
            tooltip: l10n.favorites,
            onPressed: () => ref.read(bookshelfProvider.notifier).toggleFavoritesOnly(),
          ),
          IconButton(
            icon: const Icon(Icons.mood_outlined),
            tooltip: l10n.moodTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const MoodScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            tooltip: l10n.settingsTitle,
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: l10n.createMenu,
        onPressed: _openCreateMenu,
        child: const Icon(Icons.add),
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final Widget content = _BookshelfContent(
            state: state,
            searchActive: _searchActive,
            searchController: _searchController,
            onSearchChanged: (q) => ref.read(bookshelfProvider.notifier).setSearch(q),
            onClearSearch: _toggleSearch,
            onOpenFolder: _openFolder,
            onNewFolder: _createFolder,
            onFolderTap: _openFolder,
            onFolderLongPress: _folderActions,
            onNotebookTap: _openNotebook,
            onNotebookLongPress: _notebookActions,
            onSelectTag: (tag) => ref.read(bookshelfProvider.notifier).setActiveTag(tag),
          );
          // Cap the shelf at ~1400px and center it on ultra-wide desktops;
          // phones/tablets keep the full width.
          final Widget shelf = Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1400),
              child: content,
            ),
          );
          if (constraints.maxWidth >= 720) {
            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                FolderSidebar(
                  folders: state.folders,
                  currentFolderId: state.currentFolderId,
                  onOpenFolder: _openFolder,
                  onNewFolder: _createFolder,
                ),
                Expanded(child: shelf),
              ],
            );
          }
          return shelf;
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Handlers
  // ---------------------------------------------------------------------------
  void _toggleSearch() {
    setState(() {
      _searchActive = !_searchActive;
      if (!_searchActive) {
        _searchController.clear();
        ref.read(bookshelfProvider.notifier).setSearch('');
      }
    });
  }

  void _openFolder(String? id) {
    _searchController.clear();
    ref.read(bookshelfProvider.notifier).openFolder(id);
  }

  Future<void> _openCreateMenu() async {
    final l10n = AppLocalizations.of(context);
    final action = await showModalBottomSheet<_CreateAction>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SingleChildScrollView(
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                child: Text(
                  l10n.createMenu,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: Text(l10n.newNotebook),
                onTap: () => Navigator.pop(context, _CreateAction.notebook),
              ),
              ListTile(
                leading: const Icon(Icons.create_new_folder_outlined),
                title: Text(l10n.newFolder),
                onTap: () => Navigator.pop(context, _CreateAction.folder),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    switch (action) {
      case _CreateAction.notebook:
        await _createNotebook();
      case _CreateAction.folder:
        await _createFolder();
      case null:
        break;
    }
  }

  Future<void> _createNotebook({String? folderId}) async {
    final l10n = AppLocalizations.of(context);
    final draft = await showNewNotebookDialog(context);
    if (draft == null || !mounted) return;
    await ref.read(bookshelfProvider.notifier).createNotebook(
          titleTh: draft.titleTh.isEmpty ? l10n.newNotebook : draft.titleTh,
          cover: draft.cover,
          folderId: folderId ?? state.currentFolderId,
        );
  }

  Future<void> _createFolder({String? parentId}) async {
    final draft = await showNewFolderDialog(context);
    if (draft == null || !mounted) return;
    await ref.read(bookshelfProvider.notifier).createFolder(
          nameTh: draft.nameTh,
          color: draft.color,
          emojiIcon: draft.emojiIcon,
          parentId: parentId ?? state.currentFolderId,
        );
  }

  void _openNotebook(NotebookModel notebook) {
    // Open the notebook in a tab and show the workspace (book mode + canvas).
    ref.read(tabSessionProvider.notifier).open(notebook.id);
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const WorkspaceScreen()),
    );
  }

  Future<void> _notebookActions(NotebookModel notebook) async {
    final notifier = ref.read(bookshelfProvider.notifier);
    await showNotebookActionsSheet(
      context,
      notebook: notebook,
      onToggleFavorite: () => notifier.toggleFavorite(notebook.id),
      onAddTag: (tag) => notifier.addTag(notebook.id, tag),
      onRemoveTag: (tag) => notifier.removeTag(notebook.id, tag),
      onEditCover: () => _editCover(notebook),
      onRename: () => _renameNotebook(notebook),
      onDelete: () => _deleteNotebook(notebook),
    );
  }

  Future<void> _editCover(NotebookModel notebook) async {
    await showCoverEditorSheet(
      context,
      notebook: notebook,
      onSave: (cover) =>
          ref.read(bookshelfProvider.notifier).updateCover(notebook.id, cover),
    );
  }

  Future<void> _renameNotebook(NotebookModel notebook) async {
    final l10n = AppLocalizations.of(context);
    final name = await showRenameDialog(
      context,
      title: l10n.rename,
      currentValue: notebook.titleTh,
      hint: l10n.notebookTitleHint,
    );
    if (name != null && name.isNotEmpty) {
      await ref.read(bookshelfProvider.notifier).renameNotebook(notebook.id, name);
    }
  }

  Future<void> _deleteNotebook(NotebookModel notebook) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDeleteConfirmDialog(context, l10n.deleteNotebookMessage);
    if (confirmed) {
      await ref.read(bookshelfProvider.notifier).deleteNotebook(notebook.id);
    }
  }

  Future<void> _folderActions(FolderModel folder) async {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(bookshelfProvider.notifier);
    await showFolderActionsSheet(
      context,
      folder: folder,
      onRename: () async {
        final name = await showRenameDialog(
          context,
          title: l10n.rename,
          currentValue: folder.nameTh,
          hint: l10n.folderName,
        );
        if (name != null && name.isNotEmpty) {
          await notifier.renameFolder(folder.id, name);
        }
      },
      onDelete: () async {
        final confirmed = await showDeleteConfirmDialog(context, l10n.deleteFolderMessage);
        if (confirmed) {
          await notifier.deleteFolder(folder.id);
        }
      },
    );
  }

  BookshelfState get state => ref.watch(bookshelfProvider);
}

enum _CreateAction { notebook, folder }

/// Scrollable bookshelf content: search, tag filter, breadcrumbs, sub-folder
/// cards and the notebook grid.
class _BookshelfContent extends StatelessWidget {
  const _BookshelfContent({
    required this.state,
    required this.searchActive,
    required this.searchController,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onOpenFolder,
    required this.onNewFolder,
    required this.onFolderTap,
    required this.onFolderLongPress,
    required this.onNotebookTap,
    required this.onNotebookLongPress,
    required this.onSelectTag,
  });

  final BookshelfState state;
  final bool searchActive;
  final TextEditingController searchController;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final void Function(String? id) onOpenFolder;
  final VoidCallback onNewFolder;
  final void Function(String id) onFolderTap;
  final void Function(FolderModel folder) onFolderLongPress;
  final void Function(NotebookModel notebook) onNotebookTap;
  final void Function(NotebookModel notebook) onNotebookLongPress;
  final void Function(String? tag) onSelectTag;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    final List<FolderModel> visibleFolders = state.visibleFolders;
    final List<NotebookModel> visibleNotebooks = state.visibleNotebooks;
    final Map<String, FolderModel> foldersById = {
      for (final folder in state.folders) folder.id: folder,
    };

    // Empty-state copy depends on context (search vs folder vs root).
    final bool nothingVisible = visibleFolders.isEmpty && visibleNotebooks.isEmpty;
    final String? emptyMessage = nothingVisible
        ? (state.isSearching
            ? l10n.noSearchResults
            : (state.currentFolderId != null ? l10n.folderEmpty : l10n.bookshelfEmpty))
        : null;
    final String? emptyHint = nothingVisible && !state.isSearching ? l10n.bookshelfEmptyHint : null;

    return CustomScrollView(
      slivers: [
        if (searchActive)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
              child: _SearchField(
                controller: searchController,
                onChanged: onSearchChanged,
                onClear: onClearSearch,
              ),
            ),
          ),
        if (state.allTags.isNotEmpty || state.activeTag != null)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: TagFilterBar(
                tags: state.allTags,
                activeTag: state.activeTag,
                onSelect: onSelectTag,
              ),
            ),
          ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: BreadcrumbBar(
              trail: state.breadcrumbIds(),
              foldersById: foldersById,
              onOpenFolder: onOpenFolder,
            ),
          ),
        ),
        if (visibleFolders.isNotEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: 150,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                scrollDirection: Axis.horizontal,
                itemCount: visibleFolders.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, index) {
                  final folder = visibleFolders[index];
                  return FolderCard(
                    folder: folder,
                    itemCount: countItemsInFolder(folder, state),
                    onTap: () => onFolderTap(folder.id),
                  );
                },
              ),
            ),
          ),
        NotebookGridSliver(
          notebooks: visibleNotebooks,
          onNotebookTap: onNotebookTap,
          onNotebookLongPress: onNotebookLongPress,
          emptyMessage: emptyMessage,
          emptyHint: emptyHint,
        ),
      ],
    );
  }
}

/// Pinned pill search field (DESIGN.md search-input: full pill, 44px height).
class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Container(
      height: AppConstants.touchTarget,
      decoration: BoxDecoration(
        color: scheme.surface.withValues(alpha: 0.8),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.6)),
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        textInputAction: TextInputAction.search,
        decoration: InputDecoration(
          hintText: l10n.searchHint,
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: IconButton(
            icon: const Icon(Icons.clear, size: 18),
            tooltip: l10n.close,
            onPressed: onClear,
          ),
          border: InputBorder.none,
          contentPadding: EdgeInsets.zero,
        ),
      ),
    );
  }
}
