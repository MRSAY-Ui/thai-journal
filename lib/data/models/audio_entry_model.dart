import 'dart:convert';
import 'dart:typed_data';

import 'package:hive/hive.dart';

/// One stroke's presence inside an audio recording timeline (Phase 6).
///
/// Not a Hive-registered model (no TypeID) - serialized as a plain map inside
/// [AudioEntryModelAdapter].
class StrokeTimelineEntry {
  final String strokeId;
  final int startMs;
  final int endMs;

  const StrokeTimelineEntry({
    required this.strokeId,
    required this.startMs,
    required this.endMs,
  });

  factory StrokeTimelineEntry.fromMap(Map<dynamic, dynamic> map) => StrokeTimelineEntry(
        strokeId: map['strokeId'] as String? ?? '',
        startMs: (map['startMs'] as num?)?.toInt() ?? 0,
        endMs: (map['endMs'] as num?)?.toInt() ?? 0,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'strokeId': strokeId,
        'startMs': startMs,
        'endMs': endMs,
      };

  @override
  String toString() => 'StrokeTimelineEntry($strokeId, $startMs-$endMs ms)';
}

/// TypeID 14 - Voice recording + stroke timeline sync (PLAN.md Section 2).
///
/// `audioBlob` holds the encoded recording (Web Audio API MediaRecorder ->
/// IndexedDB on web). Playback highlights every stroke whose
/// `timestampMs <= currentMs` (audioSyncProvider, Phase 6).
@HiveType(typeId: 14)
class AudioEntryModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String notebookId;

  @HiveField(2)
  final String pageId;

  @HiveField(3)
  final int durationMs;

  /// Raw encoded audio bytes (webm/ogg on web).
  @HiveField(4)
  final Uint8List audioBlob;

  @HiveField(5)
  final List<StrokeTimelineEntry> strokeTimeline;

  const AudioEntryModel({
    required this.id,
    required this.notebookId,
    required this.pageId,
    required this.durationMs,
    required this.audioBlob,
    required this.strokeTimeline,
  });

  AudioEntryModel copyWith({
    String? id,
    String? notebookId,
    String? pageId,
    int? durationMs,
    Uint8List? audioBlob,
    List<StrokeTimelineEntry>? strokeTimeline,
  }) =>
      AudioEntryModel(
        id: id ?? this.id,
        notebookId: notebookId ?? this.notebookId,
        pageId: pageId ?? this.pageId,
        durationMs: durationMs ?? this.durationMs,
        audioBlob: audioBlob ?? this.audioBlob,
        strokeTimeline: strokeTimeline ?? this.strokeTimeline,
      );

  /// JSON serialization for backups (Phase 7 - BackupService). Audio bytes are
  /// embedded base64 so the whole entry survives in a single JSON document.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'notebookId': notebookId,
        'pageId': pageId,
        'durationMs': durationMs,
        'audioBlobBase64': base64Encode(audioBlob),
        'strokeTimeline': strokeTimeline.map((t) => t.toMap()).toList(),
      };

  factory AudioEntryModel.fromJson(Map<String, dynamic> json) => AudioEntryModel(
        id: json['id'] as String? ?? '',
        notebookId: json['notebookId'] as String? ?? '',
        pageId: json['pageId'] as String? ?? '',
        durationMs: json['durationMs'] as int? ?? 0,
        audioBlob: base64Decode(json['audioBlobBase64'] as String? ?? ''),
        strokeTimeline: ((json['strokeTimeline'] as List?) ?? const [])
            .map((e) => StrokeTimelineEntry.fromMap(e as Map<dynamic, dynamic>))
            .toList(),
      );

  @override
  String toString() => 'AudioEntryModel($id, page:$pageId, ${durationMs}ms, '
      '${strokeTimeline.length} sync points)';
}

/// TypeAdapter for [AudioEntryModel] - TypeID 14 (PLAN.md Section 2 registry).
class AudioEntryModelAdapter extends TypeAdapter<AudioEntryModel> {
  @override
  final int typeId = 14;

  @override
  AudioEntryModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return AudioEntryModel(
      id: fields[0] as String,
      notebookId: fields[1] as String? ?? '',
      pageId: fields[2] as String? ?? '',
      durationMs: fields[3] as int? ?? 0,
      audioBlob: (fields[4] as Uint8List?) ?? Uint8List(0),
      strokeTimeline: (fields[5] as List?)
              ?.map((e) => StrokeTimelineEntry.fromMap(e as Map<dynamic, dynamic>))
              .toList() ??
          const <StrokeTimelineEntry>[],
    );
  }

  @override
  void write(BinaryWriter writer, AudioEntryModel obj) {
    writer
      ..writeByte(6)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.notebookId)
      ..writeByte(2)
      ..write(obj.pageId)
      ..writeByte(3)
      ..write(obj.durationMs)
      ..writeByte(4)
      // NOTE: generic write() frames the Uint8List as a byteList frame;
      // writeByteList() alone would omit the frame header and corrupt the stream.
      ..write(obj.audioBlob)
      ..writeByte(5)
      ..write(obj.strokeTimeline.map((t) => t.toMap()).toList());
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is AudioEntryModelAdapter && other.typeId == typeId;
}
