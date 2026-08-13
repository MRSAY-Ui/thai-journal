import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../data/models/notebook_model.dart';
import '../../providers/bookshelf_provider.dart';
import '../../providers/tab_session_provider.dart';
import '../book_mode/book_mode_screen.dart';
import 'tab_bar.dart';

/// Phase 5 workspace: the 40px multi-tab bar on top, the active notebook's
/// content below. Each tab shows the notebook in Book Mode (page flip);
/// tapping a page (or the edit button) opens the Canvas editor for it.
class WorkspaceScreen extends ConsumerWidget {
  const WorkspaceScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(tabSessionProvider);
    final bookshelf = ref.watch(bookshelfProvider);

    final NotebookModel? active =
        session.activeNotebookId == null ? null : bookshelf.notebookById(session.activeNotebookId!);

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: <Widget>[
            const TabBar40(),
            const Divider(height: 1),
            Expanded(
              child: active == null
                  ? _EmptyWorkspace(onBrowse: () => Navigator.of(context).pop())
                  : BookModeScreen(notebookId: active.id),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyWorkspace extends StatelessWidget {
  const _EmptyWorkspace({required this.onBrowse});

  final VoidCallback onBrowse;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.auto_stories_outlined, size: 56),
          const SizedBox(height: 12),
          Text(l10n.bookshelfEmptyHint, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: onBrowse,
            icon: const Icon(Icons.menu_book_rounded),
            label: Text(l10n.bookshelfTitle),
          ),
        ],
      ),
    );
  }
}
