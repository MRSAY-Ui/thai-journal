import 'package:hive/hive.dart';

/// The 10 supported moods (PLAN.md Section 2 - MoodEntryModel).
enum MoodType {
  happy('😊'),
  calm('😌'),
  excited('🤩'),
  anxious('😟'),
  sad('😢'),
  crying('😭'),
  angry('😠'),
  tired('😴'),
  loved('🥰'),
  focused('🧘');

  const MoodType(this.emoji);

  final String emoji;

  String get wire => name;

  static MoodType fromWire(String? value) {
    for (final mood in MoodType.values) {
      if (mood.name == value) return mood;
    }
    return MoodType.happy;
  }
}

/// TypeID 4 - A daily mood journal entry (PLAN.md Section 2).
///
/// One entry per day; the journal feature renders a calendar heatmap from
/// these (Phase 6/7 provider: moodProvider).
@HiveType(typeId: 4)
class MoodEntryModel {
  @HiveField(0)
  final String id;

  /// Date at midnight (local time) so the calendar heatmap keys are stable.
  @HiveField(1)
  final DateTime date;

  /// One of [MoodType] wire values.
  @HiveField(2)
  final String mood;

  @HiveField(3)
  final String? noteTextTh;

  /// Denormalized emoji for fast rendering without enum lookup.
  @HiveField(4)
  final String emoji;

  const MoodEntryModel({
    required this.id,
    required this.date,
    required this.mood,
    required this.emoji,
    this.noteTextTh,
  });

  MoodType get moodType => MoodType.fromWire(mood);

  MoodEntryModel copyWith({
    String? id,
    DateTime? date,
    String? mood,
    String? noteTextTh,
    String? emoji,
  }) =>
      MoodEntryModel(
        id: id ?? this.id,
        date: date ?? this.date,
        mood: mood ?? this.mood,
        noteTextTh: noteTextTh ?? this.noteTextTh,
        emoji: emoji ?? this.emoji,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'date': date.toIso8601String(),
        'mood': mood,
        'noteTextTh': noteTextTh,
        'emoji': emoji,
      };

  factory MoodEntryModel.fromJson(Map<String, dynamic> json) => MoodEntryModel(
        id: json['id'] as String? ?? '',
        date: DateTime.tryParse(json['date'] as String? ?? '') ?? DateTime.now(),
        mood: json['mood'] as String? ?? MoodType.happy.wire,
        noteTextTh: json['noteTextTh'] as String?,
        emoji: json['emoji'] as String? ?? MoodType.happy.emoji,
      );

  @override
  String toString() => 'MoodEntryModel(${date.toIso8601String()}, $moodType)';
}

/// TypeAdapter for [MoodEntryModel] - TypeID 4 (PLAN.md Section 2 registry).
class MoodEntryModelAdapter extends TypeAdapter<MoodEntryModel> {
  @override
  final int typeId = 4;

  @override
  MoodEntryModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    final moodWire = fields[2] as String? ?? MoodType.happy.wire;
    return MoodEntryModel(
      id: fields[0] as String,
      date: fields[1] as DateTime,
      mood: moodWire,
      noteTextTh: fields[3] as String?,
      emoji: fields[4] as String? ?? MoodType.fromWire(moodWire).emoji,
    );
  }

  @override
  void write(BinaryWriter writer, MoodEntryModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.date)
      ..writeByte(2)
      ..write(obj.mood)
      ..writeByte(3)
      ..write(obj.noteTextTh)
      ..writeByte(4)
      ..write(obj.emoji);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is MoodEntryModelAdapter && other.typeId == typeId;
}
