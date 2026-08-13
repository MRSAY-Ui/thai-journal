import 'package:flutter/material.dart';

import '../../../../data/models/notebook_model.dart';
import 'book_cover_3d.dart';

/// Responsive notebook grid sliver, rendered inside the bookshelf's
/// CustomScrollView. Column count adapts to the available width (~210px per
/// cover): 2 columns on phones, 3-4 on tablets, 5-6+ on desktop, so covers
/// keep a consistent size on every screen (PLAN.md Phase 2 grid, responsive).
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
        // ~210px per cover -> 2 columns on phones, more on wider screens.
        gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 210,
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
/// Hovering (desktop) lifts the cover slightly and shows a pointer cursor.
class NotebookCard extends StatefulWidget {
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
  State<NotebookCard> createState() => _NotebookCardState();
}

class _NotebookCardState extends State<NotebookCard> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedScale(
        scale: _hover ? 1.02 : 1.0,
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOut,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: BookCover3D(
                cover: widget.notebook.cover,
                titleTh: widget.notebook.titleTh,
                seed: widget.notebook.id.hashCode,
                onTap: widget.onTap,
                onLongPress: widget.onLongPress,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    widget.notebook.titleTh,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ),
                if (widget.notebook.isFavorite)
                  Icon(Icons.star_rounded, size: 18, color: theme.colorScheme.primary),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
