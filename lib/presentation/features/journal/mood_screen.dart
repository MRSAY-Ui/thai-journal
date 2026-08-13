import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/date_th.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../data/models/mood_entry_model.dart';
import '../../providers/mood_provider.dart';
import '../../providers/settings_provider.dart';

/// Phase 7 mood journal: pick today's mood from the 10 emoji, add a Thai
/// note, and browse the history list (sorted newest first).
class MoodScreen extends ConsumerStatefulWidget {
  const MoodScreen({super.key});

  @override
  ConsumerState<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends ConsumerState<MoodScreen> {
  final TextEditingController _noteController = TextEditingController();
  final DateTime _selectedDay = _today();

  static DateTime _today() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day);
  }

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final moodState = ref.watch(moodProvider);
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(moodProvider.notifier);

    final MoodEntryModel? todayEntry = moodState.entryFor(_selectedDay);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.moodTitle)),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 32),
        children: <Widget>[
          // ---- Today's date + mood emoji grid ----------------------------------
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
            child: Text(
              thaiDateFull(DateTime.now(), buddhistEra: settings.buddhistEraEnabled),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: <Widget>[
                for (final mood in MoodType.values)
                  _MoodChip(
                    emoji: mood.emoji,
                    label: _moodLabel(mood, l10n),
                    selected: todayEntry?.moodType == mood,
                    onTap: () async {
                      await notifier.setMood(_selectedDay, mood);
                      if (!context.mounted) return;
                      final messenger = ScaffoldMessenger.of(context);
                      messenger
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          SnackBar(content: Text('${mood.emoji} ${l10n.moodSaved}')),
                        );
                    },
                  ),
              ],
            ),
          ),
          // ---- Note for today --------------------------------------------------
          if (todayEntry != null) ...<Widget>[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: TextField(
                controller: _noteController
                  ..text = todayEntry.noteTextTh ?? '',
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: l10n.moodNote,
                  hintText: l10n.moodNoteHint,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Align(
                alignment: Alignment.centerRight,
                child: FilledButton.icon(
                  onPressed: () async {
                    await notifier.setNote(_selectedDay, _noteController.text.trim());
                    if (!context.mounted) return;
                    final messenger = ScaffoldMessenger.of(context);
                    messenger
                      ..hideCurrentSnackBar()
                      ..showSnackBar(SnackBar(content: Text(l10n.moodSaved)));
                  },
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(l10n.save),
                ),
              ),
            ),
          ],
          const Divider(height: 32),
          // ---- History ---------------------------------------------------------
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              l10n.moodHistory,
              style: Theme.of(context)
                  .textTheme
                  .titleMedium
                  ?.copyWith(fontWeight: FontWeight.w600),
            ),
          ),
          if (moodState.entries.isEmpty)
            Padding(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Text(l10n.moodEmpty, style: Theme.of(context).textTheme.bodyMedium),
              ),
            )
          else
            for (final entry in moodState.sortedByDateDesc)
              ListTile(
                leading: Text(entry.emoji, style: const TextStyle(fontSize: 28)),
                title: Text(
                  thaiDateFull(entry.date, buddhistEra: settings.buddhistEraEnabled),
                ),
                subtitle: entry.noteTextTh?.isNotEmpty == true ? Text(entry.noteTextTh!) : null,
                trailing: IconButton(
                  tooltip: l10n.moodDelete,
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => notifier.delete(entry.id),
                ),
              ),
        ],
      ),
    );
  }

  static String _moodLabel(MoodType mood, AppLocalizations l10n) {
    switch (mood) {
      case MoodType.happy:
        return l10n.moodHappy;
      case MoodType.calm:
        return l10n.moodCalm;
      case MoodType.excited:
        return l10n.moodExcited;
      case MoodType.anxious:
        return l10n.moodAnxious;
      case MoodType.sad:
        return l10n.moodSad;
      case MoodType.crying:
        return l10n.moodCrying;
      case MoodType.angry:
        return l10n.moodAngry;
      case MoodType.tired:
        return l10n.moodTired;
      case MoodType.loved:
        return l10n.moodLoved;
      case MoodType.focused:
        return l10n.moodFocused;
    }
  }
}

class _MoodChip extends StatelessWidget {
  const _MoodChip({
    required this.emoji,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String emoji;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 84,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? scheme.primaryContainer : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(16),
          border: selected ? Border.all(color: scheme.primary, width: 2) : null,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                color: selected ? scheme.primary : scheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
