import 'package:flutter/material.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../data/models/folder_model.dart';
import '../../../../data/models/book_cover_model.dart';
import '../../../../data/models/notebook_model.dart';
import 'book_cover_3d.dart';
import 'folder_widgets.dart';

/// Result of the "new notebook" dialog.
typedef NotebookDraft = ({String titleTh, BookCoverModel cover});

/// Result of the "new folder" dialog.
typedef FolderDraft = ({String nameTh, int color, String emojiIcon});

/// Opens the "create new folder" dialog.
Future<FolderDraft?> showNewFolderDialog(BuildContext context) {
  return showDialog<FolderDraft>(
    context: context,
    builder: (_) => const _NewFolderDialog(),
  );
}

/// Opens the "create new notebook" dialog with a live 3D cover editor.
Future<NotebookDraft?> showNewNotebookDialog(BuildContext context) {
  return showDialog<NotebookDraft>(
    context: context,
    builder: (_) => const _NewNotebookDialog(),
  );
}

/// Opens the shared rename dialog.
Future<String?> showRenameDialog(
  BuildContext context, {
  required String title,
  required String currentValue,
  String? hint,
}) {
  return showDialog<String>(
    context: context,
    builder: (context) => _RenameDialog(title: title, currentValue: currentValue, hint: hint),
  );
}

/// Opens a delete confirmation dialog; resolves true when confirmed.
Future<bool> showDeleteConfirmDialog(BuildContext context, String message) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => _DeleteConfirmDialog(message: message),
  );
  return result ?? false;
}

/// Bottom sheet with notebook actions: favorite, tags, cover, rename, delete.
Future<void> showNotebookActionsSheet(
  BuildContext context, {
  required NotebookModel notebook,
  required VoidCallback onToggleFavorite,
  required void Function(String tag) onAddTag,
  required void Function(String tag) onRemoveTag,
  required VoidCallback onEditCover,
  required VoidCallback onRename,
  required VoidCallback onDelete,
}) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => SingleChildScrollView(
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text(
                notebook.titleTh,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          ListTile(
            leading: Icon(
              notebook.isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
              color: notebook.isFavorite ? Colors.amber : null,
            ),
            title: Text(
              notebook.isFavorite ? l10n.removeFromFavorites : l10n.addToFavorites,
            ),
            onTap: () {
              Navigator.pop(sheetContext);
              onToggleFavorite();
            },
          ),
          ListTile(
            leading: const Icon(Icons.sell_outlined),
            title: Text(l10n.addTag),
            onTap: () async {
              final String? tag = await _showTagDialog(sheetContext, notebook, onRemoveTag);
              if (!sheetContext.mounted) return;
              Navigator.pop(sheetContext);
              if (tag != null && tag.trim().isNotEmpty) onAddTag(tag.trim());
            },
          ),
          ListTile(
            leading: const Icon(Icons.palette_outlined),
            title: Text(l10n.editCover),
            onTap: () {
              Navigator.pop(sheetContext);
              onEditCover();
            },
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.rename),
            onTap: () {
              Navigator.pop(sheetContext);
              onRename();
            },
          ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: Text(l10n.delete, style: const TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(sheetContext);
                onDelete();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

/// Bottom sheet with folder actions: rename, delete.
Future<void> showFolderActionsSheet(
  BuildContext context, {
  required FolderModel folder,
  required VoidCallback onRename,
  required VoidCallback onDelete,
}) {
  final l10n = AppLocalizations.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => SingleChildScrollView(
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Row(
                children: [
                  Text(folder.emojiIcon, style: const TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    folder.nameTh,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
              ],
            ),
          ),
          ListTile(
            leading: const Icon(Icons.edit_outlined),
            title: Text(l10n.rename),
            onTap: () {
              Navigator.pop(sheetContext);
              onRename();
            },
          ),
            ListTile(
              leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
              title: Text(l10n.delete, style: const TextStyle(color: Colors.redAccent)),
              onTap: () {
                Navigator.pop(sheetContext);
                onDelete();
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    ),
  );
}

/// Opens the cover editor as a bottom sheet; resolves true when saved.
Future<bool> showCoverEditorSheet(
  BuildContext context, {
  required NotebookModel notebook,
  required void Function(BookCoverModel cover) onSave,
}) async {
  final BookCoverModel? result = await showModalBottomSheet<BookCoverModel>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: EdgeInsets.only(
        left: 20,
        right: 20,
        bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
      ),
      child: _CoverEditorSheet(initial: notebook.cover, previewTitle: notebook.titleTh),
    ),
  );
  if (result != null) {
    onSave(result);
    return true;
  }
  return false;
}

// ---------------------------------------------------------------------------
// New folder
// ---------------------------------------------------------------------------
class _NewFolderDialog extends StatefulWidget {
  const _NewFolderDialog();

  @override
  State<_NewFolderDialog> createState() => _NewFolderDialogState();
}

class _NewFolderDialogState extends State<_NewFolderDialog> {
  final TextEditingController _nameController = TextEditingController();
  String _emoji = kFolderEmojis.first;
  int _color = kCoverColorSwatches[1];

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return AlertDialog(
      title: Text(l10n.newFolder),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _nameController,
              autofocus: true,
              maxLength: 40,
              decoration: InputDecoration(
                labelText: l10n.folderName,
                hintText: l10n.folderPlaceholder,
                counterText: '',
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
              onSubmitted: (_) => _submit(),
            ),
            const SizedBox(height: 16),
            Text(l10n.coverColor, style: theme.textTheme.labelMedium),
            const SizedBox(height: 8),
            _ColorSwatchRow(selected: _color, onSelect: (c) => setState(() => _color = c)),
            const SizedBox(height: 16),
            Text(l10n.editCover, style: theme.textTheme.labelMedium),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final emoji in kFolderEmojis)
                  _EmojiChoice(
                    emoji: emoji,
                    selected: emoji == _emoji,
                    onTap: () => setState(() => _emoji = emoji),
                  ),
              ],
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.create),
        ),
      ],
    );
  }

  void _submit() {
    final String name = _nameController.text.trim();
    if (name.isEmpty) return;
    Navigator.pop(context, (nameTh: name, color: _color, emojiIcon: _emoji));
  }
}

// ---------------------------------------------------------------------------
// New notebook
// ---------------------------------------------------------------------------
class _NewNotebookDialog extends StatefulWidget {
  const _NewNotebookDialog();

  @override
  State<_NewNotebookDialog> createState() => _NewNotebookDialogState();
}

class _NewNotebookDialogState extends State<_NewNotebookDialog> {
  final TextEditingController _titleController = TextEditingController();
  BookCoverModel _cover = BookCoverModel.defaults();

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return AlertDialog(
      title: Text(l10n.newNotebook),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleController,
              autofocus: true,
              maxLength: 40,
              decoration: InputDecoration(
                labelText: l10n.notebookTitle,
                hintText: l10n.notebookTitleHint,
                counterText: '',
                border: const OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(14)),
                ),
              ),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 16),
            CoverEditorSection(
              cover: _cover,
              onChanged: (cover) => setState(() => _cover = cover),
              previewTitle: _titleController.text.trim().isEmpty ? 'บันทึกใจ' : _titleController.text,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: _submit,
          child: Text(l10n.create),
        ),
      ],
    );
  }

  void _submit() {
    final String title = _titleController.text.trim();
    Navigator.pop(
      context,
      (titleTh: title.isEmpty ? AppLocalizations.of(context).newNotebook : title, cover: _cover),
    );
  }
}

// ---------------------------------------------------------------------------
// Shared cover editor (dialog + sheet)
// ---------------------------------------------------------------------------
/// Live 3D cover preview + color / font / texture / banner controls.
class CoverEditorSection extends StatelessWidget {
  const CoverEditorSection({
    super.key,
    required this.cover,
    required this.onChanged,
    required this.previewTitle,
    this.previewSeed = 1,
  });

  final BookCoverModel cover;
  final ValueChanged<BookCoverModel> onChanged;
  final String previewTitle;
  final int previewSeed;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: SizedBox(
            width: 140,
            height: 182,
            child: BookCover3D(
              cover: cover,
              titleTh: previewTitle,
              seed: previewSeed,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Text(l10n.coverColor, style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        _ColorSwatchRow(selected: cover.baseColor, onSelect: (c) => onChanged(cover.copyWith(baseColor: c))),
        const SizedBox(height: 16),
        Text(l10n.coverTitleFont, style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        Row(
          children: [
            for (final font in kCoverTitleFonts)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: _ChoiceChip(
                  label: _fontLabel(l10n, font),
                  selected: cover.titleFont == font,
                  onTap: () => onChanged(cover.copyWith(titleFont: font)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l10n.coverTexture, style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final texture in kCoverTextureIds)
              _ChoiceChip(
                label: _textureLabel(l10n, texture),
                selected: cover.textureId == texture,
                onTap: () => onChanged(cover.copyWith(textureId: texture)),
              ),
          ],
        ),
        const SizedBox(height: 16),
        Text(l10n.coverBanner, style: theme.textTheme.labelMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final banner in kCoverBannerStyles)
              _ChoiceChip(
                label: _bannerLabel(l10n, banner),
                selected: cover.bannerStyle == banner,
                onTap: () => onChanged(cover.copyWith(bannerStyle: banner)),
              ),
          ],
        ),
      ],
    );
  }

  String _fontLabel(AppLocalizations l10n, String font) => switch (font) {
        'Mali' => l10n.fontMali,
        'Itim' => l10n.fontItim,
        'Charm' => l10n.fontCharm,
        _ => font,
      };

  String _textureLabel(AppLocalizations l10n, String texture) => switch (texture) {
        'kraft' => l10n.textureKraft,
        'linen' => l10n.textureLinen,
        'blackboard' => l10n.textureBlackboard,
        _ => l10n.textureNone,
      };

  String _bannerLabel(AppLocalizations l10n, String banner) => switch (banner) {
        'top' => l10n.bannerTop,
        'bottom' => l10n.bannerBottom,
        'center' => l10n.bannerCenter,
        _ => l10n.bannerNone,
      };
}

class _CoverEditorSheet extends StatefulWidget {
  const _CoverEditorSheet({required this.initial, required this.previewTitle});

  final BookCoverModel initial;
  final String previewTitle;

  @override
  State<_CoverEditorSheet> createState() => _CoverEditorSheetState();
}

class _CoverEditorSheetState extends State<_CoverEditorSheet> {
  late BookCoverModel _cover = widget.initial;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.editCover,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 12),
          CoverEditorSection(
            cover: _cover,
            onChanged: (cover) => setState(() => _cover = cover),
            previewTitle: widget.previewTitle,
            previewSeed: 2,
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: () => Navigator.pop(context, _cover),
                child: Text(l10n.save),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Rename + delete + tag dialogs
// ---------------------------------------------------------------------------
class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.title, required this.currentValue, this.hint});

  final String title;
  final String currentValue;
  final String? hint;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller =
      TextEditingController(text: widget.currentValue);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLength: 40,
        decoration: InputDecoration(
          hintText: widget.hint,
          counterText: '',
          border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
          ),
        ),
        onSubmitted: (_) => _submit(),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(l10n.cancel)),
        FilledButton(onPressed: _submit, child: Text(l10n.save)),
      ],
    );
  }

  void _submit() {
    final String value = _controller.text.trim();
    if (value.isEmpty) return;
    Navigator.pop(context, value);
  }
}

class _DeleteConfirmDialog extends StatelessWidget {
  const _DeleteConfirmDialog({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.deleteConfirmTitle),
      content: Text(message),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: Text(l10n.cancel)),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.redAccent),
          onPressed: () => Navigator.pop(context, true),
          child: Text(l10n.delete),
        ),
      ],
    );
  }
}

/// Tag picker: existing tags (removable) + free-text entry.
Future<String?> _showTagDialog(
  BuildContext context,
  NotebookModel notebook,
  void Function(String tag) onRemoveTag,
) {
  final l10n = AppLocalizations.of(context);
  final TextEditingController controller = TextEditingController();

  return showDialog<String>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(l10n.addTag),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: controller,
            autofocus: true,
            maxLength: 20,
            decoration: InputDecoration(
              hintText: l10n.tagPlaceholder,
              counterText: '',
              border: const OutlineInputBorder(
                borderRadius: BorderRadius.all(Radius.circular(14)),
              ),
            ),
            onSubmitted: (value) => Navigator.pop(dialogContext, value),
          ),
          if (notebook.tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final tag in notebook.tags)
                  InputChip(
                    label: Text('#$tag'),
                    onDeleted: () => onRemoveTag(tag),
                    deleteButtonTooltipMessage: l10n.delete,
                  ),
              ],
            ),
          ],
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.cancel)),
        FilledButton(
          onPressed: () => Navigator.pop(dialogContext, controller.text),
          child: Text(l10n.add),
        ),
      ],
    ),
  );
}

// ---------------------------------------------------------------------------
// Small shared controls
// ---------------------------------------------------------------------------
class _ColorSwatchRow extends StatelessWidget {
  const _ColorSwatchRow({required this.selected, required this.onSelect});

  final int selected;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        for (final swatch in kCoverColorSwatches)
          _ColorSwatch(color: swatch, selected: swatch == selected, onTap: () => onSelect(swatch)),
      ],
    );
  }
}

class _ColorSwatch extends StatelessWidget {
  const _ColorSwatch({required this.color, required this.selected, required this.onTap});

  final int color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color c = Color(color);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: c,
          shape: BoxShape.circle,
          border: Border.all(
            color: selected ? Theme.of(context).colorScheme.primary : Colors.black12,
            width: selected ? 3 : 1,
          ),
        ),
        child: selected
            ? Icon(
                Icons.check,
                size: 18,
                color: c.computeLuminance() > 0.5 ? Colors.black54 : Colors.white,
              )
            : null,
      ),
    );
  }
}

class _EmojiChoice extends StatelessWidget {
  const _EmojiChoice({required this.emoji, required this.selected, required this.onTap});

  final String emoji;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? scheme.primary : scheme.outlineVariant,
            width: selected ? 2 : 1,
          ),
        ),
        child: Text(emoji, style: const TextStyle(fontSize: 22)),
      ),
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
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
              color: selected ? scheme.onPrimary : scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }
}
