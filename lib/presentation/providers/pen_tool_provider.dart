import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/pen_presets.dart';
import '../../data/models/stroke_model.dart';

/// Active canvas tool. Pens are selected through [PenToolState.penType] with
/// [CanvasTool.pen].
enum CanvasTool {
  pen,
  lasso,
  eraser,
  fill,
  hand;

  String get wire => name;

  static CanvasTool fromWire(String? value) {
    for (final tool in CanvasTool.values) {
      if (tool.name == value) return tool;
    }
    return CanvasTool.pen;
  }
}

/// Toolbar state (PLAN.md Section 2 - penToolProvider:
/// `<PenType, Color, thickness, presetSlots[4]>`).
class PenToolState {
  final CanvasTool tool;
  final PenType penType;
  final int colorValue;
  final double thickness;

  /// The four preset slots shown under the color wheel.
  final List<PenPreset> presets;

  const PenToolState({
    this.tool = CanvasTool.pen,
    this.penType = PenType.ballpoint,
    this.colorValue = 0xFF1D1D1F,
    this.thickness = 2.0,
    this.presets = PenPresets.defaults,
  });

  bool get isPenActive => tool == CanvasTool.pen;

  PenToolState copyWith({
    CanvasTool? tool,
    PenType? penType,
    int? colorValue,
    double? thickness,
    List<PenPreset>? presets,
  }) =>
      PenToolState(
        tool: tool ?? this.tool,
        penType: penType ?? this.penType,
        colorValue: colorValue ?? this.colorValue,
        thickness: thickness ?? this.thickness,
        presets: presets ?? this.presets,
      );
}

class PenToolNotifier extends StateNotifier<PenToolState> {
  PenToolNotifier() : super(const PenToolState());

  /// Selects a pen (switches to the pen tool) with its default color/thickness.
  void selectPen(PenType penType) {
    final PenPreset preset = PenDefaults.of(penType);
    state = state.copyWith(
      tool: CanvasTool.pen,
      penType: penType,
      colorValue: preset.colorValue,
      thickness: preset.thickness,
    );
  }

  void selectTool(CanvasTool tool) {
    state = state.copyWith(tool: tool);
  }

  void setColor(int colorValue) {
    state = state.copyWith(colorValue: colorValue);
  }

  void setThickness(double thickness) {
    state = state.copyWith(thickness: thickness);
  }

  void setPreset(int index, PenPreset preset) {
    final List<PenPreset> presets = List<PenPreset>.of(state.presets);
    presets[index] = preset;
    state = state.copyWith(presets: presets);
  }

  /// Applies a preset slot to the current pen + color + thickness.
  void applyPreset(PenPreset preset) {
    state = state.copyWith(
      tool: CanvasTool.pen,
      penType: preset.penType,
      colorValue: preset.colorValue,
      thickness: preset.thickness,
    );
  }
}

final penToolProvider = StateNotifierProvider<PenToolNotifier, PenToolState>(
  (ref) => PenToolNotifier(),
);
