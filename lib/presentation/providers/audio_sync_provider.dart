import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/services/audio_service.dart';
import '../../core/services/hive_service.dart';
import '../../data/models/audio_entry_model.dart';
import '../../data/models/page_model.dart';

/// Phase of the audio sync engine (PLAN.md Section 2 - audioSyncProvider).
enum AudioSyncPhase { idle, recording, playing, paused }

/// Per-page audio state: the recorded entry, the playback phase and the
/// current playback position (drives stroke illumination).
class AudioSyncState {
  final String? pageId;
  final AudioEntryModel? entry;
  final AudioSyncPhase phase;
  final Duration position;
  final DateTime? recordingStartedAt;

  const AudioSyncState({
    this.pageId,
    this.entry,
    this.phase = AudioSyncPhase.idle,
    this.position = Duration.zero,
    this.recordingStartedAt,
  });

  bool get isRecording => phase == AudioSyncPhase.recording;
  bool get isPlaying => phase == AudioSyncPhase.playing;
  bool get isPaused => phase == AudioSyncPhase.paused;

  /// Timestamp for a stroke started right now: relative to the recording
  /// start while recording (audio sync), epoch milliseconds otherwise.
  int get strokeTimestampMs {
    if (recordingStartedAt != null) {
      return DateTime.now().difference(recordingStartedAt!).inMilliseconds;
    }
    return DateTime.now().millisecondsSinceEpoch;
  }

  AudioSyncState copyWith({
    String? Function()? pageId,
    AudioEntryModel? Function()? entry,
    AudioSyncPhase? phase,
    Duration? position,
    DateTime? Function()? recordingStartedAt,
  }) =>
      AudioSyncState(
        pageId: pageId != null ? pageId() : this.pageId,
        entry: entry != null ? entry() : this.entry,
        phase: phase ?? this.phase,
        position: position ?? this.position,
        recordingStartedAt:
            recordingStartedAt != null ? recordingStartedAt() : this.recordingStartedAt,
      );
}

class AudioSyncNotifier extends StateNotifier<AudioSyncState> {
  AudioSyncNotifier() : super(const AudioSyncState()) {
    _subscriptions.add(
      AudioService.onPositionChanged.listen((position) {
        state = state.copyWith(position: position, phase: AudioSyncPhase.playing);
      }),
    );
    _subscriptions.add(
      AudioService.onComplete.listen((_) {
        state = state.copyWith(
          phase: AudioSyncPhase.idle,
          position: state.entry?.durationMs != null
              ? Duration(milliseconds: state.entry!.durationMs)
              : state.position,
        );
      }),
    );
  }

  static const Uuid _uuid = Uuid();
  final List<StreamSubscription<dynamic>> _subscriptions = <StreamSubscription<dynamic>>[];

  /// Loads the audio entry for [pageId] (if any) into the active state.
  Future<void> openPage(String pageId) async {
    AudioEntryModel? entry;
    for (final candidate in HiveService.audioEntryBox.values) {
      if (candidate.pageId == pageId) {
        entry = candidate;
        break;
      }
    }
    state = AudioSyncState(pageId: pageId, entry: entry);
  }

  // ---------------------------------------------------------------------------
  // Recording
  // ---------------------------------------------------------------------------
  Future<bool> startRecording() async {
    if (state.pageId == null || state.isRecording) return false;
    final bool started = await AudioService.startRecording();
    if (!started) return false;
    state = state.copyWith(
      phase: AudioSyncPhase.recording,
      recordingStartedAt: () => DateTime.now(),
    );
    return true;
  }

  /// Stops recording, persists an [AudioEntryModel] and builds the stroke
  /// timeline from the page's strokes.
  Future<void> stopRecording() async {
    final Uint8List? bytes = await AudioService.stopRecording();
    final DateTime? startedAt = state.recordingStartedAt;
    if (bytes == null || startedAt == null) {
      state = state.copyWith(
        phase: AudioSyncPhase.idle,
        recordingStartedAt: () => null,
      );
      return;
    }
    final Duration duration = DateTime.now().difference(startedAt);

    final PageModel? page =
        state.pageId == null ? null : HiveService.pageBox.get(state.pageId!);
    final List<StrokeTimelineEntry> timeline = <StrokeTimelineEntry>[];
    if (page != null) {
      for (final strokeId in page.strokeIds) {
        final stroke = HiveService.strokeBox.get(strokeId);
        if (stroke == null) continue;
        timeline.add(StrokeTimelineEntry(
          strokeId: strokeId,
          startMs: stroke.timestampMs,
          endMs: stroke.timestampMs + 400,
        ));
      }
    }

    final AudioEntryModel entry = AudioEntryModel(
      id: _uuid.v4(),
      notebookId: page?.notebookId ?? '',
      pageId: state.pageId ?? '',
      durationMs: duration.inMilliseconds,
      audioBlob: bytes,
      strokeTimeline: timeline,
    );
    await HiveService.audioEntryBox.put(entry.id, entry);

    state = AudioSyncState(
      pageId: state.pageId,
      entry: entry,
      phase: AudioSyncPhase.idle,
      position: duration,
    );
  }

  Future<void> cancelRecording() async {
    await AudioService.cancelRecording();
    state = state.copyWith(
      phase: AudioSyncPhase.idle,
      recordingStartedAt: () => null,
    );
  }

  // ---------------------------------------------------------------------------
  // Playback
  // ---------------------------------------------------------------------------
  Future<void> play() async {
    final AudioEntryModel? entry = state.entry;
    if (entry == null || entry.audioBlob.isEmpty) return;
    await AudioService.playBytes(entry.audioBlob);
    state = state.copyWith(
      phase: AudioSyncPhase.playing,
      position: Duration.zero,
    );
  }

  Future<void> pause() async {
    await AudioService.pause();
    state = state.copyWith(phase: AudioSyncPhase.paused);
  }

  Future<void> resume() async {
    await AudioService.resume();
    state = state.copyWith(phase: AudioSyncPhase.playing);
  }

  Future<void> seek(int milliseconds) async {
    await AudioService.seek(Duration(milliseconds: milliseconds));
    state = state.copyWith(position: Duration(milliseconds: milliseconds));
  }

  Future<void> stopPlayback() async {
    await AudioService.stopPlayback();
    state = state.copyWith(phase: AudioSyncPhase.idle, position: Duration.zero);
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}

final audioSyncProvider = StateNotifierProvider<AudioSyncNotifier, AudioSyncState>(
  (ref) => AudioSyncNotifier(),
);
