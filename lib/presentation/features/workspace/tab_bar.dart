import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../data/models/notebook_model.dart';
import '../../providers/bookshelf_provider.dart';
import '../../providers/tab_session_provider.dart';

/// 40px GoodNotes-style multi-tab bar (PLAN.md Phase 5).
///
/// Shows the open notebook tabs horizontally; the active tab is highlighted.
/// "+" opens a picker to add another notebook as a tab.
class TabBar40 extends ConsumerWidget {
  const TabBar40({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(tabSessionProvider);
    final bookshelf = ref.watch(bookshelfProvider);
    final l10n = AppLocalizations.of(context);

    final List<NotebookModel> tabs = <NotebookModel>[
      for (final id in session.openNotebookIds)
        if (bookshelf.notebookById(id) != null) bookshelf.notebookById(id)!,
    ];

    return Container(
      height: AppConstants.multiTabBarHeight,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Row(
        children: <Widget>[
          Expanded(
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 8),
              itemCount: tabs.length,
              separatorBuilder: (_, __) => const SizedBox(width: 4),
              itemBuilder: (context, index) {
                final notebook = tabs[index];
                final bool active = notebook.id == session.activeNotebookId;
                return _TabChip(
                  notebook: notebook,
                  active: active,
                  onTap: () => ref.read(tabSessionProvider.notifier).switchTo(notebook.id),
                  onClose: () => ref.read(tabSessionProvider.notifier).closeTab(notebook.id),
                );
              },
            ),
          ),
          IconButton(
            tooltip: l10n.tabNew,
            icon: const Icon(Icons.add, size: 18),
            onPressed: () => _addTab(context, ref, bookshelf),
          ),
        ],
      ),
    );
  }

  Future<void> _addTab(
    BuildContext context,
    WidgetRef ref,
    BookshelfState bookshelf,
  ) async {
    final l10n = AppLocalizations.of(context);
    final Set<String> openIds = ref.read(tabSessionProvider).openNotebookIds.toSet();
    final List<NotebookModel> candidates =
        bookshelf.notebooks.where((n) => !openIds.contains(n.id)).toList();
    if (candidates.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.bookshelfEmptyHint)));
      return;
    }
    final NotebookModel? picked = await showModalBottomSheet<NotebookModel>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                l10n.tabNew,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
            for (final notebook in candidates)
              ListTile(
                leading: const Icon(Icons.menu_book_rounded),
                title: Text(notebook.titleTh),
                onTap: () => Navigator.pop(context, notebook),
              ),
          ],
        ),
      ),
    );
    if (picked != null && context.mounted) {
      await ref.read(tabSessionProvider.notifier).open(picked.id);
    }
  }
}

class _TabChip extends StatelessWidget {
  const _TabChip({
    required this.notebook,
    required this.active,
    required this.onTap,
    required this.onClose,
  });

  final NotebookModel notebook;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Material(
      color: active ? scheme.primaryContainer : scheme.surface,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: active ? scheme.primary : Color(notebook.cover.baseColor),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 6),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Text(
                  notebook.titleTh,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              GestureDetector(
                onTap: onClose,
                behavior: HitTestBehavior.opaque,
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close, size: 12),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
