import 'package:hive/hive.dart';

import 'sticker_instance_model.dart';

/// TypeID 1 - A single page inside a notebook (PLAN.md Section 2).
///
/// A page owns a list of stroke ids (strokes are addressed by id so the
/// canvas provider can mutate them without rewriting the page) and a list of
/// fully nested [StickerInstanceModel]s.
@HiveType(typeId: 1)
class PageModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String notebookId;

  /// Zero-based page position inside the notebook (book mode flips by this).
  @HiveField(2)
  final int index;

  @HiveField(3)
  final List<String> strokeIds;

  @HiveField(4)
  final List<StickerInstanceModel> stickerInstances;

  /// References [PaperTemplateModel.id] (see lib/core/constants/paper_templates.dart).
  @HiveField(5)
  final String paperTemplateId;

  /// Texture overlay key (e.g. 'sepia-grain', 'dark-grain', 'linen', 'none').
  @HiveField(6)
  final String backgroundTexture;

  const PageModel({
    required this.id,
    required this.notebookId,
    required this.index,
    required this.strokeIds,
    required this.stickerInstances,
    required this.paperTemplateId,
    required this.backgroundTexture,
  });

  PageModel copyWith({
    String? id,
    String? notebookId,
    int? index,
    List<String>? strokeIds,
    List<StickerInstanceModel>? stickerInstances,
    String? paperTemplateId,
    String? backgroundTexture,
  }) =>
      PageModel(
        id: id ?? this.id,
        notebookId: notebookId ?? this.notebookId,
        index: index ?? this.index,
        strokeIds: strokeIds ?? this.strokeIds,
        stickerInstances: stickerInstances ?? this.stickerInstances,
        paperTemplateId: paperTemplateId ?? this.paperTemplateId,
        backgroundTexture: backgroundTexture ?? this.backgroundTexture,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'notebookId': notebookId,
        'index': index,
        'strokeIds': strokeIds,
        'stickerInstances': stickerInstances.map((s) => s.toJson()).toList(),
        'paperTemplateId': paperTemplateId,
        'backgroundTexture': backgroundTexture,
      };

  factory PageModel.fromJson(Map<String, dynamic> json) => PageModel(
        id: json['id'] as String? ?? '',
        notebookId: json['notebookId'] as String? ?? '',
        index: json['index'] as int? ?? 0,
        strokeIds: ((json['strokeIds'] as List?) ?? const []).cast<String>(),
        stickerInstances: ((json['stickerInstances'] as List?) ?? const [])
            .map((e) => StickerInstanceModel.fromJson((e as Map).cast<String, dynamic>()))
            .toList(),
        paperTemplateId: json['paperTemplateId'] as String? ?? 'paper_blank',
        backgroundTexture: json['backgroundTexture'] as String? ?? 'none',
      );

  @override
  String toString() => 'PageModel($id, nb:$notebookId, #$index, ${strokeIds.length} strokes)';
}

/// TypeAdapter for [PageModel] - TypeID 1 (PLAN.md Section 2 registry).
class PageModelAdapter extends TypeAdapter<PageModel> {
  @override
  final int typeId = 1;

  @override
  PageModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PageModel(
      id: fields[0] as String,
      notebookId: fields[1] as String,
      index: fields[2] as int? ?? 0,
      strokeIds: (fields[3] as List?)?.cast<String>() ?? <String>[],
      stickerInstances:
          (fields[4] as List?)?.cast<StickerInstanceModel>() ?? <StickerInstanceModel>[],
      paperTemplateId: fields[5] as String? ?? 'paper_blank',
      backgroundTexture: fields[6] as String? ?? 'none',
    );
  }

  @override
  void write(BinaryWriter writer, PageModel obj) {
    writer
      ..writeByte(7)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.notebookId)
      ..writeByte(2)
      ..write(obj.index)
      ..writeByte(3)
      ..write(obj.strokeIds)
      ..writeByte(4)
      ..write(obj.stickerInstances)
      ..writeByte(5)
      ..write(obj.paperTemplateId)
      ..writeByte(6)
      ..write(obj.backgroundTexture);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is PageModelAdapter && other.typeId == typeId;
}
