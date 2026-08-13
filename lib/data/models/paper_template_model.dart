import 'package:hive/hive.dart';

/// Paper template types (PLAN.md Section 2 - PaperTemplateModel).
///
/// `paper_templates.dart` in core/constants exposes 15 concrete templates
/// built on these 12 types (the extra 3 are width/variant combinations).
enum PaperTemplateType {
  blank,
  lined,
  grid,
  dot,
  eyeCare,
  dark,
  cornell,
  music,
  engineering,
  vocab,
  planner,
  decorative;

  String get wire => name;

  static PaperTemplateType fromWire(String? value) {
    for (final type in PaperTemplateType.values) {
      if (type.name == value) return type;
    }
    return PaperTemplateType.blank;
  }
}

/// A tappable hyperlink region on a hyperlinked template (e.g. planner).
///
/// Not a Hive-registered model (no TypeID) - serialized as a plain map inside
/// [PaperTemplateModelAdapter].
class LinkRegion {
  final String id;
  final double x;
  final double y;
  final double width;
  final double height;

  /// Page to jump to when tapped (book mode navigation).
  final int targetPageIndex;

  const LinkRegion({
    required this.id,
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.targetPageIndex,
  });

  factory LinkRegion.fromMap(Map<dynamic, dynamic> map) => LinkRegion(
        id: map['id'] as String? ?? '',
        x: (map['x'] as num).toDouble(),
        y: (map['y'] as num).toDouble(),
        width: (map['width'] as num).toDouble(),
        height: (map['height'] as num).toDouble(),
        targetPageIndex: (map['targetPageIndex'] as num).toInt(),
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'x': x,
        'y': y,
        'width': width,
        'height': height,
        'targetPageIndex': targetPageIndex,
      };
}

/// TypeID 3 - Paper template definition (PLAN.md Section 2).
///
/// Templates are static configuration (see core/constants/paper_templates.dart)
/// but persist so user-chosen templates survive restarts.
@HiveType(typeId: 3)
class PaperTemplateModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final String nameTh;

  /// One of [PaperTemplateType] wire values.
  @HiveField(2)
  final String type;

  @HiveField(3)
  final bool isHyperlinked;

  @HiveField(4)
  final List<LinkRegion> linkRegions;

  const PaperTemplateModel({
    required this.id,
    required this.nameTh,
    required this.type,
    this.isHyperlinked = false,
    this.linkRegions = const <LinkRegion>[],
  });

  PaperTemplateType get templateType => PaperTemplateType.fromWire(type);

  PaperTemplateModel copyWith({
    String? id,
    String? nameTh,
    String? type,
    bool? isHyperlinked,
    List<LinkRegion>? linkRegions,
  }) =>
      PaperTemplateModel(
        id: id ?? this.id,
        nameTh: nameTh ?? this.nameTh,
        type: type ?? this.type,
        isHyperlinked: isHyperlinked ?? this.isHyperlinked,
        linkRegions: linkRegions ?? this.linkRegions,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'nameTh': nameTh,
        'type': type,
        'isHyperlinked': isHyperlinked,
        'linkRegions': linkRegions.map((r) => r.toMap()).toList(),
      };

  factory PaperTemplateModel.fromJson(Map<String, dynamic> json) => PaperTemplateModel(
        id: json['id'] as String? ?? '',
        nameTh: json['nameTh'] as String? ?? '',
        type: json['type'] as String? ?? PaperTemplateType.blank.wire,
        isHyperlinked: json['isHyperlinked'] as bool? ?? false,
        linkRegions: ((json['linkRegions'] as List?) ?? const [])
            .map((e) => LinkRegion.fromMap(e as Map<dynamic, dynamic>))
            .toList(),
      );

  @override
  String toString() => 'PaperTemplateModel($id, $nameTh)';
}

/// TypeAdapter for [PaperTemplateModel] - TypeID 3 (PLAN.md Section 2 registry).
class PaperTemplateModelAdapter extends TypeAdapter<PaperTemplateModel> {
  @override
  final int typeId = 3;

  @override
  PaperTemplateModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return PaperTemplateModel(
      id: fields[0] as String,
      nameTh: fields[1] as String? ?? '',
      type: fields[2] as String? ?? PaperTemplateType.blank.wire,
      isHyperlinked: fields[3] as bool? ?? false,
      linkRegions: (fields[4] as List?)
              ?.map((e) => LinkRegion.fromMap(e as Map<dynamic, dynamic>))
              .toList() ??
          const <LinkRegion>[],
    );
  }

  @override
  void write(BinaryWriter writer, PaperTemplateModel obj) {
    writer
      ..writeByte(5)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.nameTh)
      ..writeByte(2)
      ..write(obj.type)
      ..writeByte(3)
      ..write(obj.isHyperlinked)
      ..writeByte(4)
      ..write(obj.linkRegions.map((r) => r.toMap()).toList());
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is PaperTemplateModelAdapter && other.typeId == typeId;
}
