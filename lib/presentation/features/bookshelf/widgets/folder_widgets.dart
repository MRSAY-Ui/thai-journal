import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../data/models/folder_model.dart';
import '../../../providers/bookshelf_provider.dart';

/// Playful folder emoji presets (Phase 2).
const List<String> kFolderEmojis = <String>[
  '📁', '📔', '📚', '✏️', '🎨', '⭐', '🎵', '🌸', '🗂️', '❤️', '🧠', '🌙',
];

/// Left-side folder tree (PLAN.md Phase 2 - FolderModel nested hierarchy UI).
class FolderSidebar extends StatefulWidget {
  const FolderSidebar({
    super.key,
    required this.folders,
    required this.currentFolderId,
    required this.onOpenFolder,
    required this.onNewFolder,
  });

  final List<FolderModel> folders;
  final String? currentFolderId;
  final void Function(String? folderId) onOpenFolder;
  final VoidCallback onNewFolder;

  @override
  State<FolderSidebar> createState() => _FolderSidebarState();
}

class _FolderSidebarState extends State<FolderSidebar> {
  /// Expansion state per folder id (in-memory only, not persisted).
  final Set<String> _expanded = <String>{};

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Container(
      width: 240,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface.withValues(alpha: 0.5),
        border: Border(
          right: BorderSide(color: theme.dividerColor.withValues(alpha: 0.5)),
        ),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Text(
                l10n.bookshelfTitle,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              children: [
                _SidebarTile(
                  icon: Icons.auto_stories_rounded,
                  label: l10n.allNotebooks,
                  selected: widget.currentFolderId == null,
                  onTap: () => widget.onOpenFolder(null),
                ),
                const SizedBox(height: 4),
                for (final folder in _rootFolders())
                  _FolderNode(
                    folder: folder,
                    depth: 0,
                    foldersById: _foldersById,
                    expanded: _expanded,
                    currentFolderId: widget.currentFolderId,
                    onToggle: (id) => setState(() {
                      if (!_expanded.add(id)) _expanded.remove(id);
                    }),
                    onOpen: widget.onOpenFolder,
                  ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: widget.onNewFolder,
                icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                label: Text(l10n.newFolder),
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size.fromHeight(44),
                  shape: const StadiumBorder(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  List<FolderModel> _rootFolders() =>
      widget.folders.where((f) => f.parentId == null).toList(growable: false);

  Map<String, FolderModel> get _foldersById => {
        for (final folder in widget.folders) folder.id: folder,
      };
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primaryContainer.withValues(alpha: 0.6) : Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 20, color: selected ? scheme.primary : scheme.onSurfaceVariant),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? scheme.primary : scheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FolderNode extends StatelessWidget {
  const _FolderNode({
    required this.folder,
    required this.depth,
    required this.foldersById,
    required this.expanded,
    required this.currentFolderId,
    required this.onToggle,
    required this.onOpen,
  });

  final FolderModel folder;
  final int depth;
  final Map<String, FolderModel> foldersById;
  final Set<String> expanded;
  final String? currentFolderId;
  final void Function(String id) onToggle;
  final void Function(String? id) onOpen;

  @override
  Widget build(BuildContext context) {
    final bool isExpanded = expanded.contains(folder.id);
    final bool hasChildren = folder.subFolderIds.isNotEmpty;
    final bool selected = currentFolderId == folder.id;
    final scheme = Theme.of(context).colorScheme;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.only(left: depth * 16.0),
          child: Material(
            color: selected ? scheme.primaryContainer.withValues(alpha: 0.6) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () => onOpen(folder.id),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    if (hasChildren)
                      InkWell(
                        onTap: () => onToggle(folder.id),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.all(2),
                          child: Icon(
                            isExpanded ? Icons.expand_more : Icons.chevron_right,
                            size: 18,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      )
                    else
                      const SizedBox(width: 22),
                    const SizedBox(width: 4),
                    Text(folder.emojiIcon, style: const TextStyle(fontSize: 16)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        folder.nameTh,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                          color: selected ? scheme.primary : scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        if (isExpanded)
          for (final subId in folder.subFolderIds)
            if (foldersById.containsKey(subId))
              _FolderNode(
                folder: foldersById[subId]!,
                depth: depth + 1,
                foldersById: foldersById,
                expanded: expanded,
                currentFolderId: currentFolderId,
                onToggle: onToggle,
                onOpen: onOpen,
              ),
      ],
    );
  }
}

/// Horizontal tappable folder card shown above the notebook grid.
class FolderCard extends StatelessWidget {
  const FolderCard({
    super.key,
    required this.folder,
    required this.itemCount,
    required this.onTap,
  });

  final FolderModel folder;
  final int itemCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final Color accent = Color(folder.color);

    return SizedBox(
      width: 132,
      child: Material(
        color: accent.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: accent.withValues(alpha: 0.35)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(folder.emojiIcon, style: const TextStyle(fontSize: 28)),
                const Spacer(),
                Text(
                  folder.nameTh,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 2),
                Text(
                  l10n.itemsInFolder(itemCount),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Breadcrumb trail: root -> ... -> current folder.
class BreadcrumbBar extends StatelessWidget {
  const BreadcrumbBar({
    super.key,
    required this.trail,
    required this.foldersById,
    required this.onOpenFolder,
  });

  final List<String> trail;
  final Map<String, FolderModel> foldersById;
  final void Function(String? id) onOpenFolder;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _crumb(
            context,
            label: l10n.allNotebooks,
            isLast: trail.isEmpty,
            onTap: () => onOpenFolder(null),
          ),
          for (int i = 0; i < trail.length; i++)
            ..._buildCrumb(context, i, trail, foldersById, l10n, onOpenFolder),
        ],
      ),
    );
  }

  List<Widget> _buildCrumb(
    BuildContext context,
    int index,
    List<String> trail,
    Map<String, FolderModel> foldersById,
    AppLocalizations l10n,
    void Function(String?) onOpenFolder,
  ) {
    final String id = trail[index];
    final FolderModel? folder = foldersById[id];
    if (folder == null) return const <Widget>[];
    return [
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Icon(Icons.chevron_right, size: 16, color: Theme.of(context).colorScheme.outline),
      ),
      _crumb(
        context,
        label: folder.nameTh,
        isLast: index == trail.length - 1,
        onTap: () => onOpenFolder(id),
      ),
    ];
  }

  Widget _crumb(
    BuildContext context, {
    required String label,
    required bool isLast,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
        child: Text(
          label,
          style: theme.textTheme.labelLarge?.copyWith(
            fontWeight: isLast ? FontWeight.w600 : FontWeight.w400,
            color: isLast ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

/// Tag filter chips row.
class TagFilterBar extends StatelessWidget {
  const TagFilterBar({
    super.key,
    required this.tags,
    required this.activeTag,
    required this.onSelect,
  });

  final List<String> tags;
  final String? activeTag;
  final void Function(String? tag) onSelect;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _chip(
            context,
            label: l10n.allItems,
            selected: activeTag == null,
            onTap: () => onSelect(null),
          ),
          for (final tag in tags)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: _chip(
                context,
                label: '#$tag',
                selected: activeTag == tag,
                onTap: () => onSelect(tag),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(
    BuildContext context, {
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: selected ? scheme.primary : scheme.surface.withValues(alpha: 0.7),
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
              color: selected ? scheme.onPrimary : scheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

/// Counts notebooks inside a folder subtree (used by [FolderCard]).
int countItemsInFolder(FolderModel folder, BookshelfState state) {
  int count = 0;

  void walk(String folderId) {
    final FolderModel? f = state.folderById(folderId);
    if (f == null) return;
    count += f.notebookIds.length;
    for (final sub in f.subFolderIds) {
      walk(sub);
    }
  }

  walk(folder.id);
  return count;
}
