import 'package:hive/hive.dart';

/// Pen types supported by the ink engine (PLAN.md Section 2 - StrokeModel).
///
/// Stored on [StrokeModel.penType] as the enum `name` (wire string) so the
/// Hive adapter stays readable inside IndexedDB.
enum PenType {
  ballpoint,
  fountain,
  brushCalligraphy,
  neonGlow,
  pencil,
  highlighter;

  /// Wire representation persisted to Hive / JSON.
  String get wire => name;

  /// Parses a wire string, falling back to [PenType.ballpoint].
  static PenType fromWire(String? value) {
    for (final type in PenType.values) {
      if (type.name == value) return type;
    }
    return PenType.ballpoint;
  }
}

/// Perfect shapes produced by the Shape Precision Engine (PLAN.md Phase 5).
enum ShapeType {
  line,
  circle,
  rectangle,
  polygon;

  String get wire => name;

  static ShapeType? fromWire(String? value) {
    for (final type in ShapeType.values) {
      if (type.name == value) return type;
    }
    return null;
  }
}

/// A single pressure-sensitive sample along a stroke.
///
/// Not a Hive-registered model (no TypeID) - serialized as a plain map inside
/// [StrokeModelAdapter] to keep the TypeID registry exactly as specified in
/// PLAN.md Section 2.
class StrokePoint {
  final double x;
  final double y;
  final double pressure;

  const StrokePoint({
    required this.x,
    required this.y,
    this.pressure = 1.0,
  });

  factory StrokePoint.fromMap(Map<dynamic, dynamic> map) => StrokePoint(
        x: (map['x'] as num).toDouble(),
        y: (map['y'] as num).toDouble(),
        pressure: (map['pressure'] as num?)?.toDouble() ?? 1.0,
      );

  Map<String, dynamic> toMap() => <String, dynamic>{
        'x': x,
        'y': y,
        'pressure': pressure,
      };

  @override
  String toString() => 'StrokePoint($x, $y, p:$pressure)';
}

/// TypeID 2 - A single drawing stroke (PLAN.md Section 2).
///
/// Color is stored as an ARGB int ([colorValue]) with a convenience
/// [color] getter, so the adapter never depends on Flutter types.
@HiveType(typeId: 2)
class StrokeModel {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final List<StrokePoint> points;

  /// One of [PenType] wire values.
  @HiveField(2)
  final String penType;

  /// ARGB color value of the ink.
  @HiveField(3)
  final int colorValue;

  @HiveField(4)
  final double thickness;

  /// Milliseconds since recording start - drives audio sync (Phase 6).
  @HiveField(5)
  final int timestampMs;

  /// True when the stroke is a closed shape (fillable by the Fill tool).
  @HiveField(6)
  final bool isClosed;

  /// Optional ARGB fill color for closed strokes.
  @HiveField(7)
  final int? fillColorValue;

  /// One of [ShapeType] wire values when the Shape Precision Engine snapped
  /// this stroke (Phase 5); null for freehand strokes.
  @HiveField(8)
  final String? shapeType;

  const StrokeModel({
    required this.id,
    required this.points,
    required this.penType,
    required this.colorValue,
    required this.thickness,
    required this.timestampMs,
    this.isClosed = false,
    this.fillColorValue,
    this.shapeType,
  });

  PenType get pen => PenType.fromWire(penType);

  ShapeType? get shape => ShapeType.fromWire(shapeType);

  StrokeModel copyWith({
    String? id,
    List<StrokePoint>? points,
    String? penType,
    int? colorValue,
    double? thickness,
    int? timestampMs,
    bool? isClosed,
    int? Function()? fillColorValue,
    String? Function()? shapeType,
  }) =>
      StrokeModel(
        id: id ?? this.id,
        points: points ?? this.points,
        penType: penType ?? this.penType,
        colorValue: colorValue ?? this.colorValue,
        thickness: thickness ?? this.thickness,
        timestampMs: timestampMs ?? this.timestampMs,
        isClosed: isClosed ?? this.isClosed,
        fillColorValue: fillColorValue != null ? fillColorValue() : this.fillColorValue,
        shapeType: shapeType != null ? shapeType() : this.shapeType,
      );

  /// JSON serialization for backups (Phase 7 - BackupService).
  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'points': points.map((p) => p.toMap()).toList(),
        'penType': penType,
        'colorValue': colorValue,
        'thickness': thickness,
        'timestampMs': timestampMs,
        'isClosed': isClosed,
        'fillColorValue': fillColorValue,
        'shapeType': shapeType,
      };

  factory StrokeModel.fromJson(Map<String, dynamic> json) => StrokeModel(
        id: json['id'] as String? ?? '',
        points: ((json['points'] as List?) ?? const [])
            .map((e) => StrokePoint.fromMap(e as Map<dynamic, dynamic>))
            .toList(),
        penType: json['penType'] as String? ?? PenType.ballpoint.wire,
        colorValue: json['colorValue'] as int? ?? 0xFF1D1D1F,
        thickness: (json['thickness'] as num?)?.toDouble() ?? 2.0,
        timestampMs: json['timestampMs'] as int? ?? 0,
        isClosed: json['isClosed'] as bool? ?? false,
        fillColorValue: json['fillColorValue'] as int?,
        shapeType: json['shapeType'] as String?,
      );

  @override
  String toString() =>
      'StrokeModel($id, ${pen.name}, ${points.length} pts, #${colorValue.toRadixString(16)})';
}

/// TypeAdapter for [StrokeModel] - TypeID 2 (PLAN.md Section 2 registry).
class StrokeModelAdapter extends TypeAdapter<StrokeModel> {
  @override
  final int typeId = 2;

  @override
  StrokeModel read(BinaryReader reader) {
    final numOfFields = reader.readByte();
    final fields = <int, dynamic>{
      for (int i = 0; i < numOfFields; i++) reader.readByte(): reader.read(),
    };
    return StrokeModel(
      id: fields[0] as String,
      points: ((fields[1] as List?) ?? const [])
          .map((e) => StrokePoint.fromMap(e as Map<dynamic, dynamic>))
          .toList(),
      penType: fields[2] as String? ?? PenType.ballpoint.wire,
      colorValue: fields[3] as int? ?? 0xFF1D1D1F,
      thickness: fields[4] as double? ?? 2.0,
      timestampMs: fields[5] as int? ?? 0,
      isClosed: fields[6] as bool? ?? false,
      fillColorValue: fields[7] as int?,
      shapeType: fields[8] as String?,
    );
  }

  @override
  void write(BinaryWriter writer, StrokeModel obj) {
    writer
      ..writeByte(9)
      ..writeByte(0)
      ..write(obj.id)
      ..writeByte(1)
      ..write(obj.points.map((p) => p.toMap()).toList())
      ..writeByte(2)
      ..write(obj.penType)
      ..writeByte(3)
      ..write(obj.colorValue)
      ..writeByte(4)
      ..write(obj.thickness)
      ..writeByte(5)
      ..write(obj.timestampMs)
      ..writeByte(6)
      ..write(obj.isClosed)
      ..writeByte(7)
      ..write(obj.fillColorValue)
      ..writeByte(8)
      ..write(obj.shapeType);
  }

  @override
  int get hashCode => typeId.hashCode;

  @override
  bool operator ==(Object other) => other is StrokeModelAdapter && other.typeId == typeId;
}
