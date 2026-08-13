import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../data/models/sticker_instance_model.dart';
import '../../../providers/paper_provider.dart';

/// Shows the paper template picker (15 free templates, PLAN.md Section 4).
/// Returns the selected template id or null when dismissed.
Future<String?> showPaperTemplatePicker(
  BuildContext context,
  WidgetRef ref,
) async {
  final l10n = AppLocalizations.of(context);
  final templates = ref.read(paperTemplatesProvider);
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text(
              l10n.paperTemplate,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          Flexible(
            child: GridView.count(
              shrinkWrap: true,
              crossAxisCount: 3,
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.15,
              children: <Widget>[
                for (final template in templates)
                  _TemplateTile(
                    label: _templateLabel(template.id, l10n),
                    color: _templateColor(template.type),
                    onTap: () => Navigator.pop(context, template.id),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// Shows the sticker pack picker (emoji / washi / frame, offline built-ins).
/// Returns the constructed sticker or null when dismissed.
Future<StickerInstanceModel?> showStickerPicker(
  BuildContext context, {
  required String pageId,
}) async {
  return showModalBottomSheet<StickerInstanceModel>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) => _StickerPickerSheet(pageId: pageId),
  );
}

class _StickerPickerSheet extends StatefulWidget {
  const _StickerPickerSheet({required this.pageId});

  final String pageId;

  @override
  State<_StickerPickerSheet> createState() => _StickerPickerSheetState();
}

class _StickerPickerSheetState extends State<_StickerPickerSheet> {
  static const Uuid _uuid = Uuid();

  String get _pageId => widget.pageId;

  int _tab = 0;

  static const List<String> _emojiPack = <String>[
    '😊', '😍', '🥰', '😎', '🤩', '🥳', '😇', '🤗',
    '😢', '😭', '😤', '🤯', '💖', '💔', '✨', '🌟',
    '⭐', '🔥', '🎉', '🎂', '🌺', '🌸', '🌿', '🍀',
    '☕', '📚', '✏️', '🎨', '🏝️', '🌙', '☀️', '🌈',
  ];

  static const List<Color> _washiColors = <Color>[
    Color(0xFF8ECAE6),
    Color(0xFFF2CC8F),
    Color(0xFFE07A5F),
    Color(0xFF2A9D8F),
    Color(0xFFE63946),
    Color(0xFF8338EC),
    Color(0xFFFFBE0B),
    Color(0xFF90BE6D),
  ];

  static const List<Color> _frameColors = <Color>[
    Color(0xFFF2CC8F),
    Color(0xFF8ECAE6),
    Color(0xFFE07A5F),
    Color(0xFF2A9D8F),
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
            child: Text(
              l10n.addSticker,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          TabBar(
            tabs: <Tab>[
              Tab(text: l10n.stickerEmoji),
              Tab(text: l10n.stickerWashi),
              Tab(text: l10n.stickerFrame),
            ],
            onTap: (index) => setState(() => _tab = index),
          ),
          SizedBox(
            height: 200,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _tab == 0
                  ? GridView.count(
                      crossAxisCount: 8,
                      children: <Widget>[
                        for (final emoji in _emojiPack)
                          InkWell(
                            onTap: () => Navigator.pop(
                              context,
                              StickerInstanceModel(
                                id: _uuid.v4(),
                                packId: 'emoji',
                                type: 'emoji',
                                assetPath: 'emoji:$emoji',
                                x: 0,
                                y: 0,
                                scale: 1.0,
                                rotation: 0,
                                pageId: _pageId,
                              ),
                            ),
                            child: Center(
                              child: Text(emoji, style: const TextStyle(fontSize: 26)),
                            ),
                          ),
                      ],
                    )
                  : (_tab == 1
                      ? Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final color in _washiColors)
                              InkWell(
                                onTap: () => Navigator.pop(
                                  context,
                                  StickerInstanceModel(
                                    id: _uuid.v4(),
                                    packId: 'washi',
                                    type: 'washi',
                                    assetPath:
                                        'washi:#${color.toARGB32().toRadixString(16).substring(2)}',
                                    x: 0,
                                    y: 0,
                                    scale: 1.0,
                                    rotation: -0.15,
                                    pageId: _pageId,
                                  ),
                                ),
                                child: Container(
                                  width: 96,
                                  height: 28,
                                  decoration: BoxDecoration(
                                    color: color.withValues(alpha: 0.75),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                              ),
                          ],
                        )
                      : Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: <Widget>[
                            for (final color in _frameColors)
                              InkWell(
                                onTap: () => Navigator.pop(
                                  context,
                                  StickerInstanceModel(
                                    id: _uuid.v4(),
                                    packId: 'frame',
                                    type: 'frame',
                                    assetPath:
                                        'frame:#${color.toARGB32().toRadixString(16).substring(2)}',
                                    x: 0,
                                    y: 0,
                                    scale: 1.0,
                                    rotation: 0,
                                    pageId: _pageId,
                                  ),
                                ),
                                child: Container(
                                  width: 72,
                                  height: 96,
                                  decoration: BoxDecoration(
                                    border: Border.all(color: color, width: 4),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                          ],
                        )),
            ),
          ),
        ],
      ),
    );
  }
}

class _TemplateTile extends StatelessWidget {
  const _TemplateTile({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: <Widget>[
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.black12),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }
}

String _templateLabel(String id, AppLocalizations l10n) {
  switch (id) {
    case 'paper_blank':
      return l10n.paperBlank;
    case 'paper_lined':
      return l10n.paperLined;
    case 'paper_lined_wide':
      return l10n.paperLinedWide;
    case 'paper_grid':
      return l10n.paperGrid;
    case 'paper_grid_small':
      return l10n.paperGridSmall;
    case 'paper_dot':
      return l10n.paperDot;
    case 'paper_eye_care':
      return l10n.paperEyeCare;
    case 'paper_dark':
      return l10n.paperDark;
    case 'paper_cornell':
      return l10n.paperCornell;
    case 'paper_music':
      return l10n.paperMusic;
    case 'paper_engineering':
      return l10n.paperEngineering;
    case 'paper_vocab':
      return l10n.paperVocab;
    case 'paper_planner':
      return l10n.paperPlanner;
    case 'paper_planner_weekly':
      return l10n.paperPlannerWeekly;
    default:
      return l10n.paperDecorative;
  }
}

Color _templateColor(String type) {
  switch (type) {
    case 'dark':
      return const Color(0xFF26262A);
    case 'eyeCare':
      return const Color(0xFFE8F0E0);
    default:
      return const Color(0xFFFDF9EF);
  }
}
