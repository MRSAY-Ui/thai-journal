import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/services/hive_service.dart';
import '../../data/models/mood_entry_model.dart';

/// Mood journal persistence (PLAN.md Section 2 - moodProvider).
class MoodRepository {
  List<MoodEntryModel> loadAll() => HiveService.moodBox.values.toList();

  Future<void> save(MoodEntryModel entry) => HiveService.moodBox.put(entry.id, entry);

  Future<void> delete(String id) => HiveService.moodBox.delete(id);
}

final moodRepositoryProvider = Provider<MoodRepository>((ref) => MoodRepository());

/// Daily mood log: one entry per day with one of the 10 emojis + Thai note.
/// The journal screen renders a history list; a calendar heatmap can be built
/// from [MoodState.entries].
class MoodState {
  final List<MoodEntryModel> entries;

  const MoodState({this.entries = const <MoodEntryModel>[]});

  /// The entry for a given local day (null when not logged).
  MoodEntryModel? entryFor(DateTime day) {
    for (final entry in entries) {
      final DateTime d = entry.date;
      if (d.year == day.year && d.month == day.month && d.day == day.day) {
        return entry;
      }
    }
    return null;
  }

  List<MoodEntryModel> get sortedByDateDesc {
    final List<MoodEntryModel> sorted = List<MoodEntryModel>.of(entries)
      ..sort((a, b) => b.date.compareTo(a.date));
    return sorted;
  }
}

class MoodNotifier extends StateNotifier<MoodState> {
  MoodNotifier(this._repo) : super(const MoodState()) {
    _load();
  }

  final MoodRepository _repo;
  static const Uuid _uuid = Uuid();

  Future<void> _load() async {
    state = MoodState(entries: _repo.loadAll());
  }

  /// Sets (or updates) the mood for [day].
  Future<void> setMood(DateTime day, MoodType mood, {String? noteTextTh}) async {
    final MoodEntryModel? existing = state.entryFor(day);
    final MoodEntryModel entry = existing == null
        ? MoodEntryModel(
            id: _uuid.v4(),
            date: DateTime(day.year, day.month, day.day),
            mood: mood.wire,
            emoji: mood.emoji,
            noteTextTh: noteTextTh,
          )
        : existing.copyWith(
            mood: mood.wire,
            emoji: mood.emoji,
            noteTextTh: noteTextTh ?? existing.noteTextTh,
          );
    await _repo.save(entry);
    state = MoodState(
      entries: <MoodEntryModel>[
        ...state.entries.where((e) => e.id != entry.id),
        entry,
      ],
    );
  }

  /// Deletes the entry for [id].
  Future<void> delete(String id) async {
    await _repo.delete(id);
    state = MoodState(
      entries: state.entries.where((e) => e.id != id).toList(),
    );
  }

  /// Updates the Thai note for the given day's entry.
  Future<void> setNote(DateTime day, String noteTextTh) async {
    final MoodEntryModel? existing = state.entryFor(day);
    if (existing == null) return;
    final MoodEntryModel updated = existing.copyWith(noteTextTh: noteTextTh);
    await _repo.save(updated);
    state = MoodState(
      entries: state.entries.map((e) => e.id == updated.id ? updated : e).toList(),
    );
  }
}

final moodProvider = StateNotifierProvider<MoodNotifier, MoodState>(
  (ref) => MoodNotifier(ref.watch(moodRepositoryProvider)),
);
