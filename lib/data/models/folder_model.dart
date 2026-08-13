import 'package:hive/hive.dart';

/// TypeID 10 - A nested folder in the bookshelf tree (PLAN.md Section 2).
///
/// Folders form a tree via [parentId] / [subFolderIds]. Color is stored as an
/// ARGB int so the bookshelf grid (Phase 2) can tint folder cards playfully.
@HiveType(typeId: 10)
class FolderModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String nameTh;

  /// Parent folder id, or null for a root-level folder.
  @HiveField(2)
  final String? parentId;

  @HiveField(3)
  final List<String> subFolderIds;

  @HiveField(4)
  final List<String> notebookIds;

  /// ARGB color value for the folder card accent.
  @HiveField(5)
  final int color;

  /// Emoji shown as the folder icon (e.g. '📁', '⭐', '🎨').
  @HiveField(6)
  final String emojiIcon;

  const FolderModel({
    required this.id,
    required this.nameTh,
    required this.parentId,
    required this.subFolderIds,
    required this.notebookIds,
    required this.color,
    required this.emojiIcon,
  });

  /// Root folder with no children.
  factory FolderModel.leaf({
    required String id,
    required String nameTh,
    int color = 0xFFF2CC8F,
    String emojiIcon = '📁',
  }) =>
      FolderModel(
        id: id,
        nameTh: nameTh,
        parentId: null,
        subFolderIds: const <String>[],
        notebookIds: const <String>[],
        color: color,
        emojiIcon: emojiIcon,
      );

  FolderModel copyWith({
    String? id,
    String? nameTh,
    String? Function()? parentId,
    List<String>? subFolderIds,
    List<String>? notebookIds,
    int? color,
    String? emojiIcon,
  }) =>
      FolderModel(
        id: id ?? this.id,
        nameTh: nameTh ?? this.nameTh,
        parentId: parentId != null ? parentId() : this.parentId,
        subFolderIds: subFolderIds ?? this.subFolderIds,
        notebookIds: notebookIds ?? this.notebookIds,
        color: color ?? this.color,
        emojiIcon: emojiIcon ?? this.emojiIcon,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'nameTh': nameTh,
        'parentId': parentId,
        'subFolderIds': subFolderIds,
        'notebookIds': notebookIds,
        'color': color,
        'emojiIcon': emojiIcon,
      };

  factory FolderModel.fromJson(Map<String, dynamic> json) => FolderModel(
        id: json['id'] as String? ?? '',
        nameTh: json['nameTh'] as String? ?? '',
        parentId: json['parentId'] as String?,
        subFolderIds: ((json['subFolderIds'] as List?) ?? const []).cast<String>(),
        notebookIds: ((json['notebookIds'] as List?) ?? const []).cast<String>(),
        color: json['color'] as int? ?? 0xFFF2CC8F,
        emojiIcon: json['emojiIcon'] as String? ?? '📁',
      );

  @override
  String toString() => 'FolderModel($id, "$nameTh", ${subFolderIds.length} subs, '
      '${notebookIds.length} notebooks)';
}

/// TypeAdapter for [FolderModel] - TypeID 10 (PLAN.md Section 2 registry).
class FolderModelAdapter extends TypeAdapter<FolderModel> {
  @override
  final int typeId = 10;

  @override
  FolderModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return FolderModel(
      id: fields[0] as String,
      nameTh: fields[1] as String? ?? '',
      parentId: fields[2] as String?,
      subFolderIds: (fields[3] as List?)?.cast<String>() ?? <String>[],
      notebookIds: (fields[4] as List?)?.cast<String>() ?? <String>[],
      color: fields[5] as int? ?? 0xFFF2CC8F,
      emojiIcon: fields[6] as String? ?? '📁',
    );
  }

  @override
  void write(BinaryWriter writer, FolderModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.nameTh)
      ..writeByte(2)
      ..write(obj.parentId)
      ..writeByte(3)
      ..write(obj.subFolderIds)
      ..writeByte(4)
      ..write(obj.notebookIds)
      ..writeByte(5)
      ..write(obj.color)
      ..writeByte(6)
      ..write(obj.emojiIcon);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is FolderModelAdapter && other.typeId == typeId;
}
