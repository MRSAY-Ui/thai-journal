import 'package:hive/hive.dart';

/// Sticker categories (PLAN.md Section 2 - StickerInstanceModel.type).
enum StickerType {
  sticker,
  washi,
  frame;

  String get wire => name;

  static StickerType fromWire(String? value) {
    for (final type in StickerType.values) {
      if (type.name == value) return type;
    }
    return StickerType.sticker;
  }
}

/// TypeID 15 - A freely placed sticker / washi tape / frame on a page
/// (PLAN.md Section 2).
///
/// Position ([x], [y]) and scale/rotation are in page-local logical
/// coordinates so stickers survive paper template changes.
@HiveType(typeId: 15)
class StickerInstanceModel {
  @HiveField(0)
  final String id;

  /// Sticker pack id ('cute', 'study', 'washi', ...).
  @HiveField(1)
  final String packId;

  /// Asset path inside the pack (offline-bundled in Phase 7).
  @HiveField(2)
  final String assetPath;

  @HiveField(3)
  final double x;

  @HiveField(4)
  final double y;

  @HiveField(5)
  final double scale;

  /// Rotation in radians.
  @HiveField(6)
  final double rotation;

  @HiveField(7)
  final String pageId;

  /// One of [StickerType] wire values.
  @HiveField(8)
  final String type;

  const StickerInstanceModel({
    required this.id,
    required this.packId,
    required this.assetPath,
    required this.x,
    required this.y,
    required this.scale,
    required this.rotation,
    required this.pageId,
    required this.type,
  });

  StickerType get stickerType => StickerType.fromWire(type);

  StickerInstanceModel copyWith({
    String? id,
    String? packId,
    String? assetPath,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    String? pageId,
    String? type,
  }) =>
      StickerInstanceModel(
        id: id ?? this.id,
        packId: packId ?? this.packId,
        assetPath: assetPath ?? this.assetPath,
        x: x ?? this.x,
        y: y ?? this.y,
        scale: scale ?? this.scale,
        rotation: rotation ?? this.rotation,
        pageId: pageId ?? this.pageId,
        type: type ?? this.type,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'packId': packId,
        'assetPath': assetPath,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'pageId': pageId,
        'type': type,
      };

  factory StickerInstanceModel.fromJson(Map<String, dynamic> json) => StickerInstanceModel(
        id: json['id'] as String? ?? '',
        packId: json['packId'] as String? ?? '',
        assetPath: json['assetPath'] as String? ?? '',
        x: (json['x'] as num?)?.toDouble() ?? 0.0,
        y: (json['y'] as num?)?.toDouble() ?? 0.0,
        scale: (json['scale'] as num?)?.toDouble() ?? 1.0,
        rotation: (json['rotation'] as num?)?.toDouble() ?? 0.0,
        pageId: json['pageId'] as String? ?? '',
        type: json['type'] as String? ?? StickerType.sticker.wire,
      );

  @override
  String toString() => 'StickerInstanceModel($id, $packId/$assetPath @($x,$y))';
}

/// TypeAdapter for [StickerInstanceModel] - TypeID 15 (PLAN.md Section 2 registry).
class StickerInstanceModelAdapter extends TypeAdapter<StickerInstanceModel> {
  @override
  final int typeId = 15;

  @override
  StickerInstanceModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return StickerInstanceModel(
      id: fields[0] as String,
      packId: fields[1] as String? ?? '',
      assetPath: fields[2] as String? ?? '',
      x: (fields[3] as num?)?.toDouble() ?? 0.0,
      y: (fields[4] as num?)?.toDouble() ?? 0.0,
      scale: (fields[5] as num?)?.toDouble() ?? 1.0,
      rotation: (fields[6] as num?)?.toDouble() ?? 0.0,
      pageId: fields[7] as String? ?? '',
      type: fields[8] as String? ?? StickerType.sticker.wire,
    );
  }

  @override
  void write(BinaryWriter writer, StickerInstanceModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.packId)
      ..writeByte(2)
      ..write(obj.assetPath)
      ..writeByte(3)
      ..write(obj.x)
      ..writeByte(4)
      ..write(obj.y)
      ..writeByte(5)
      ..write(obj.scale)
      ..writeByte(6)
      ..write(obj.rotation)
      ..writeByte(7)
      ..write(obj.pageId)
      ..writeByte(8)
      ..write(obj.type);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is StickerInstanceModelAdapter && other.typeId == typeId;
}
