import 'dart:math' as math;
import 'dart:ui';

import '../../data/models/stroke_model.dart';

/// Ink rendering engine - pressure simulation + point sampling
/// (PLAN.md Sections 1 & 3 - ink_engine.dart).
///
/// Pointer devices on the web rarely report pressure, so the engine derives
/// it from **velocity**: slower strokes press harder (thicker ink), fast
/// flicks taper. [simulatePressure] is applied when a stroke ends, and
/// [sampleDistance] controls how densely points are stored.
class InkEngine {
  InkEngine._();

  /// Normalized pressure range (0..1), with 1.0 = full pressure.
  static const double minPressure = 0.0;
  static const double maxPressure = 1.0;

  /// Minimum gap between stored samples (logical px). Denser than this and
  /// the stroke polygon gets too heavy to render at 60fps on web.
  static const double sampleDistance = 1.5;

  /// Base pressure applied when no velocity data exists yet.
  static const double defaultPressure = 0.6;

  /// Maps a pointer velocity (px/ms) to a pressure in [minPressure, maxPressure].
  ///
  /// Slow = high pressure (heavy ink), fast = low pressure (taper). Clamped
  /// and eased so values stay in the 0.15..1.0 band.
  static double pressureForVelocity(double velocity) {
    // A stylus at rest moves ~0.2 px/ms; fast strokes reach 3+ px/ms.
    final double t = (velocity / 1.6).clamp(0.0, 1.0);
    final double eased = 1 - math.pow(1 - t, 2).toDouble(); // ease-out
    return (maxPressure - (maxPressure - 0.15) * eased).clamp(minPressure, maxPressure);
  }

  /// Applies velocity-based pressure to a raw list of samples.
  ///
  /// The first and last points keep [defaultPressure]; interior points get
  /// [pressureForVelocity] from the local speed.
  static List<StrokePoint> simulatePressure(List<StrokePoint> raw) {
    if (raw.length <= 2) {
      return raw
          .map((p) => StrokePoint(x: p.x, y: p.y, pressure: defaultPressure))
          .toList();
    }
    final List<StrokePoint> result = <StrokePoint>[
      StrokePoint(x: raw.first.x, y: raw.first.y, pressure: defaultPressure),
    ];
    for (int i = 1; i < raw.length - 1; i++) {
      final StrokePoint prev = raw[i - 1];
      final StrokePoint curr = raw[i];
      final StrokePoint next = raw[i + 1];
      final double d1 = (Offset(curr.x, curr.y) - Offset(prev.x, prev.y)).distance;
      final double d2 = (Offset(next.x, next.y) - Offset(curr.x, curr.y)).distance;
      final double velocity = math.max(d1, d2);
      result.add(
        StrokePoint(x: curr.x, y: curr.y, pressure: pressureForVelocity(velocity)),
      );
    }
    result.add(
      StrokePoint(x: raw.last.x, y: raw.last.y, pressure: defaultPressure),
    );
    return result;
  }

  /// True when [candidate] is far enough from the last stored point to be
  /// kept (coordinate-space distance).
  static bool shouldKeepPoint(Offset candidate, List<StrokePoint> points) {
    if (points.isEmpty) return true;
    final StrokePoint last = points.last;
    return (candidate - Offset(last.x, last.y)).distance >= sampleDistance;
  }

  /// Builds a completed [StrokeModel] with simulated pressure + timestamps.
  static StrokeModel finalizeStroke({
    required String id,
    required List<StrokePoint> rawPoints,
    required PenType penType,
    required int colorValue,
    required double thickness,
    required int startTimestampMs,
    required int endTimestampMs,
    bool isClosed = false,
    int? fillColorValue,
    String? shapeType,
  }) =>
      StrokeModel(
        id: id,
        points: simulatePressure(rawPoints),
        penType: penType.wire,
        colorValue: colorValue,
        thickness: thickness,
        timestampMs: startTimestampMs,
        isClosed: isClosed,
        fillColorValue: fillColorValue,
        shapeType: shapeType,
      );
}
