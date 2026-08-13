import 'package:flutter/material.dart';

import '../../../../data/models/notebook_model.dart';
import 'book_cover_3d.dart';

/// The 2-column notebook grid as a sliver (PLAN.md Phase 2 - NotebookGrid
/// 2-column), rendered inside the bookshelf's CustomScrollView. Rebuilds only
/// the grid, per PLAN.md Section 2 ("Rebuilds only grid").
class NotebookGridSliver extends StatelessWidget {
  const NotebookGridSliver({
    super.key,
    required this.notebooks,
    required this.onNotebookTap,
    required this.onNotebookLongPress,
    this.emptyMessage,
    this.emptyHint,
  });

  final List<NotebookModel> notebooks;
  final void Function(NotebookModel notebook) onNotebookTap;
  final void Function(NotebookModel notebook) onNotebookLongPress;
  final String? emptyMessage;
  final String? emptyHint;

  @override
  Widget build(BuildContext context) {
    if (notebooks.isEmpty) {
      return SliverToBoxAdapter(
        child: BookshelfEmptyState(message: emptyMessage, hint: emptyHint),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 24,
          crossAxisSpacing: 20,
          childAspectRatio: 0.66,
        ),
        delegate: SliverChildBuilderDelegate(
          childCount: notebooks.length,
          (context, index) {
            final notebook = notebooks[index];
            return NotebookCard(
              notebook: notebook,
              onTap: () => onNotebookTap(notebook),
              onLongPress: () => onNotebookLongPress(notebook),
            );
          },
        ),
      ),
    );
  }
}

/// Centered empty-state block shown when the grid has nothing to display.
class BookshelfEmptyState extends StatelessWidget {
  const BookshelfEmptyState({super.key, this.message, this.hint});

  final String? message;
  final String? hint;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(32, 48, 32, 96),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('📚', style: TextStyle(fontSize: 44, color: theme.colorScheme.outline)),
          const SizedBox(height: 12),
          Text(
            message ?? '',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium,
          ),
          if (hint != null) ...[
            const SizedBox(height: 4),
            Text(
              hint!,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.outline),
            ),
          ],
        ],
      ),
    );
  }
}

/// A single notebook: 3D cover + title + favorite badge.
class NotebookCard extends StatelessWidget {
  const NotebookCard({
    super.key,
    required this.notebook,
    required this.onTap,
    required this.onLongPress,
  });

  final NotebookModel notebook;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: BookCover3D(
            cover: notebook.cover,
            titleTh: notebook.titleTh,
            seed: notebook.id.hashCode,
            onTap: onTap,
            onLongPress: onLongPress,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: Text(
                notebook.titleTh,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),
            if (notebook.isFavorite)
              Icon(Icons.star_rounded, size: 18, color: theme.colorScheme.primary),
          ],
        ),
      ],
    );
  }
}
