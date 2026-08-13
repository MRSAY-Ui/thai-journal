import '../../data/models/stroke_model.dart';

/// A saved pen configuration (PLAN.md Section 2 - penToolProvider.presetSlots[4]).
class PenPreset {
  final PenType penType;

  /// ARGB color value.
  final int colorValue;

  final double thickness;

  const PenPreset({
    required this.penType,
    required this.colorValue,
    required this.thickness,
  });

  /// Starts a new stroke with these settings (used by the canvas engine).
  StrokeModel strokeStart({
    required String id,
    required double x,
    required double y,
    required int timestampMs,
  }) =>
      StrokeModel(
        id: id,
        points: <StrokePoint>[StrokePoint(x: x, y: y)],
        penType: penType.wire,
        colorValue: colorValue,
        thickness: thickness,
        timestampMs: timestampMs,
      );

  @override
  String toString() =>
      'PenPreset(${penType.wire}, #${colorValue.toRadixString(16)}, $thickness)';
}

/// Default color + thickness for each pen type (Phase 3 premium pens).
class PenDefaults {
  PenDefaults._();

  static const Map<PenType, PenPreset> byType = <PenType, PenPreset>{
    // Ballpoint ink (near-black)
    PenType.ballpoint: PenPreset(
      penType: PenType.ballpoint,
      colorValue: 0xFF1D1D1F,
      thickness: 2.0,
    ),
    // Fountain pen blue with ink bleed
    PenType.fountain: PenPreset(
      penType: PenType.fountain,
      colorValue: 0xFF3D5A80,
      thickness: 2.5,
    ),
    // Brush calligraphy terracotta
    PenType.brushCalligraphy: PenPreset(
      penType: PenType.brushCalligraphy,
      colorValue: 0xFFE07A5F,
      thickness: 4.0,
    ),
    // Neon glow
    PenType.neonGlow: PenPreset(
      penType: PenType.neonGlow,
      colorValue: 0xFF00E5FF,
      thickness: 4.0,
    ),
    // Pencil graphite
    PenType.pencil: PenPreset(
      penType: PenType.pencil,
      colorValue: 0xFF5A5A5E,
      thickness: 1.8,
    ),
    // Highlighter soft yellow
    PenType.highlighter: PenPreset(
      penType: PenType.highlighter,
      colorValue: 0x66F2CC8F,
      thickness: 10.0,
    ),
  };

  static PenPreset of(PenType penType) => byType[penType]!;
}

/// The four default toolbar slots (PLAN.md Phase 3 - 4 preset slots).
class PenPresets {
  PenPresets._();

  static const List<PenPreset> defaults = <PenPreset>[
    PenPreset(penType: PenType.ballpoint, colorValue: 0xFF1D1D1F, thickness: 2.0),
    PenPreset(penType: PenType.fountain, colorValue: 0xFF3D5A80, thickness: 2.5),
    PenPreset(penType: PenType.brushCalligraphy, colorValue: 0xFFE07A5F, thickness: 4.0),
    PenPreset(penType: PenType.highlighter, colorValue: 0x66F2CC8F, thickness: 9.0),
  ];
}
