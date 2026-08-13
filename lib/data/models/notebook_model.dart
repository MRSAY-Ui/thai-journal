import 'package:hive/hive.dart';

import 'book_cover_model.dart';

/// TypeID 11 - A notebook (book) on the bookshelf (PLAN.md Section 2).
///
/// A notebook owns its pages by id ([pageIds]) and embeds a
/// [BookCoverModel] for the 3D cover rendering (Phase 2).
@HiveType(typeId: 11)
class NotebookModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String titleTh;

  /// Embedded cover configuration (nested registered model, TypeID 12).
  @HiveField(2)
  final BookCoverModel cover;

  /// Ordered page ids (book mode flips pages in this order).
  @HiveField(3)
  final List<String> pageIds;

  @HiveField(4)
  final List<String> tags;

  @HiveField(5)
  final bool isFavorite;

  @HiveField(6)
  final DateTime createdAt;

  const NotebookModel({
    required this.id,
    required this.titleTh,
    required this.cover,
    required this.pageIds,
    required this.tags,
    required this.isFavorite,
    required this.createdAt,
  });

  /// New notebook with a default cover and a single empty page.
  factory NotebookModel.newNotebook({
    required String id,
    required String titleTh,
    required BookCoverModel cover,
    required String firstPageId,
    DateTime? createdAt,
  }) =>
      NotebookModel(
        id: id,
        titleTh: titleTh,
        cover: cover,
        pageIds: <String>[firstPageId],
        tags: const <String>[],
        isFavorite: false,
        createdAt: createdAt ?? DateTime.now(),
      );

  NotebookModel copyWith({
    String? id,
    String? titleTh,
    BookCoverModel? cover,
    List<String>? pageIds,
    List<String>? tags,
    bool? isFavorite,
    DateTime? createdAt,
  }) =>
      NotebookModel(
        id: id ?? this.id,
        titleTh: titleTh ?? this.titleTh,
        cover: cover ?? this.cover,
        pageIds: pageIds ?? this.pageIds,
        tags: tags ?? this.tags,
        isFavorite: isFavorite ?? this.isFavorite,
        createdAt: createdAt ?? this.createdAt,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'titleTh': titleTh,
        'cover': cover.toJson(),
        'pageIds': pageIds,
        'tags': tags,
        'isFavorite': isFavorite,
        'createdAt': createdAt.toIso8601String(),
      };

  factory NotebookModel.fromJson(Map<String, dynamic> json) => NotebookModel(
        id: json['id'] as String? ?? '',
        titleTh: json['titleTh'] as String? ?? '',
        cover: BookCoverModel.fromJson((json['cover'] as Map?)?.cast<String, dynamic>() ?? {}),
        pageIds: ((json['pageIds'] as List?) ?? const []).cast<String>(),
        tags: ((json['tags'] as List?) ?? const []).cast<String>(),
        isFavorite: json['isFavorite'] as bool? ?? false,
        createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
            DateTime.fromMillisecondsSinceEpoch(0),
      );

  @override
  String toString() => 'NotebookModel($id, "$titleTh", ${pageIds.length} pages, '
      'fav:$isFavorite)';
}

/// TypeAdapter for [NotebookModel] - TypeID 11 (PLAN.md Section 2 registry).
class NotebookModelAdapter extends TypeAdapter<NotebookModel> {
  @override
  final int typeId = 11;

  @override
  NotebookModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return NotebookModel(
      id: fields[0] as String,
      titleTh: fields[1] as String? ?? '',
      cover: fields[2] as BookCoverModel? ?? BookCoverModel.defaults(),
      pageIds: (fields[3] as List?)?.cast<String>() ?? <String>[],
      tags: (fields[4] as List?)?.cast<String>() ?? <String>[],
      isFavorite: fields[5] as bool? ?? false,
      createdAt: fields[6] as DateTime? ?? DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  @override
  void write(BinaryWriter writer, NotebookModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.titleTh)
      ..writeByte(2)
      ..write(obj.cover)
      ..writeByte(3)
      ..write(obj.pageIds)
      ..writeByte(4)
      ..write(obj.tags)
      ..writeByte(5)
      ..write(obj.isFavorite)
      ..writeByte(6)
      ..write(obj.createdAt);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is NotebookModelAdapter && other.typeId == typeId;
}
