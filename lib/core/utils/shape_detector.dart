import 'dart:math' as math;
import 'dart:ui';

import '../../data/models/stroke_model.dart';
import '../constants/app_constants.dart';

/// The result of snapping a freehand stroke into a perfect shape.
class ShapeResult {
  final ShapeType type;
  final List<Offset> points;

  const ShapeResult(this.type, this.points);
}

/// Shape Precision Engine - "hold pen 500ms at end to snap" (PLAN.md
/// Sections 1 & 5 - shape_detector.dart).
///
/// Classifies a freehand stroke into a perfect **line**, **circle**,
/// **rectangle** or **polygon** using geometry heuristics:
/// - nearly straight path -> line (endpoints)
/// - closed path with high roundness -> circle (centroid + radius)
/// - closed path simplified to 4 near-right-angle corners -> rectangle
/// - closed path with 3-8 corners -> polygon (simplified vertices)
class ShapeDetector {
  ShapeDetector._();

  /// The 500ms hold window defined by the blueprint (Phase 5 spec).
  static const Duration holdDuration = AppConstants.shapeSnapHoldDuration;

  /// Snaps [points] into a perfect shape, or returns null when the stroke is
  /// too freehand to classify.
  static ShapeResult? snap(List<Offset> points, {double tolerance = 6}) {
    if (points.length < 3) return null;
    final double pathLength = _pathLength(points);
    if (pathLength < 12) return null;

    final Offset first = points.first;
    final Offset last = points.last;

    // Closed loops are shapes (circle/rect/polygon); open strokes can be a
    // line. Check closedness FIRST - when first == last the deviation from
    // the degenerate chord is 0, which would otherwise misclassify every
    // closed loop as a line.
    final bool closed = (first - last).distance < pathLength * 0.12;
    if (!closed) {
      // --- Line: straight enough that the max deviation from the chord is tiny.
      final double deviation = _maxDeviationFromLine(points, first, last);
      if (deviation < math.max(3.0, pathLength * 0.04)) {
        return ShapeResult(ShapeType.line, <Offset>[first, last]);
      }
      return null;
    }

    // For classification the closing duplicate (last == first) is stripped -
    // it would otherwise collapse Douglas-Peucker corner detection.
    final List<Offset> loop = (first - last).distance < 1.0
        ? points.sublist(0, points.length - 1)
        : points;
    final double loopLength = _pathLength(loop);

    // --- Circle: closed loop with high compactness.
    final double area = _polygonArea(loop);
    final double roundness = 4 * math.pi * area / (loopLength * loopLength);
    if (roundness >= 0.8 && loop.length >= 8) {
      final Offset center = _centroid(loop);
      double radius = 0;
      for (final Offset p in loop) {
        radius = math.max(radius, (p - center).distance);
      }
      return ShapeResult(ShapeType.circle, _circlePoints(center, radius));
    }

    // --- Polygon: simplify to corners via Douglas-Peucker.
    final List<Offset> corners =
        _simplify(loop, tolerance: math.max(4.0, loopLength * 0.02));
    if (corners.length < 3 || corners.length > 8) return null;

    // --- Rectangle: exactly 4 corners, all angles near 90 degrees.
    if (corners.length == 4 && _isRectangle(corners)) {
      final Offset a = corners[0];
      final Offset b = corners[1];
      final Offset c = corners[2];
      final Offset d = corners[3];
      // Use the axis-aligned bounding box for a crisp rectangle.
      final Rect box = _boundingBox(<Offset>[a, b, c, d]);
      return ShapeResult(
        ShapeType.rectangle,
        <Offset>[
          box.topLeft,
          box.topRight,
          box.bottomRight,
          box.bottomLeft,
          box.topLeft,
        ],
      );
    }

    return ShapeResult(
      ShapeType.polygon,
      <Offset>[...orderedCorners(corners), orderedCorners(corners).first],
    );
  }

  /// Corners sorted counter-clockwise (used by the painter).
  static List<Offset> orderedCorners(List<Offset> corners) => _orderByAngle(corners);

  // ---------------------------------------------------------------------------
  // Geometry helpers
  // ---------------------------------------------------------------------------
  static double _pathLength(List<Offset> points) {
    double length = 0;
    for (int i = 1; i < points.length; i++) {
      length += (points[i] - points[i - 1]).distance;
    }
    return length;
  }

  static double _maxDeviationFromLine(List<Offset> points, Offset a, Offset b) {
    double maxDeviation = 0;
    final double lenSq = (b - a).distanceSquared;
    if (lenSq == 0) return 0;
    for (final Offset p in points) {
      final double t =
          (((p.dx - a.dx) * (b.dx - a.dx)) + ((p.dy - a.dy) * (b.dy - a.dy))) / lenSq;
      final double clamped = t.clamp(0.0, 1.0);
      final Offset projection = Offset(
        a.dx + clamped * (b.dx - a.dx),
        a.dy + clamped * (b.dy - a.dy),
      );
      maxDeviation = math.max(maxDeviation, (p - projection).distance);
    }
    return maxDeviation;
  }

  static double _polygonArea(List<Offset> points) {
    double sum = 0;
    for (int i = 0, j = points.length - 1; i < points.length; j = i++) {
      sum += (points[j].dx * points[i].dy) - (points[i].dx * points[j].dy);
    }
    return sum.abs() / 2;
  }

  static Offset _centroid(List<Offset> points) {
    double cx = 0, cy = 0;
    for (final Offset p in points) {
      cx += p.dx;
      cy += p.dy;
    }
    return Offset(cx / points.length, cy / points.length);
  }

  static Rect _boundingBox(List<Offset> points) {
    double minX = points.first.dx, maxX = points.first.dx;
    double minY = points.first.dy, maxY = points.first.dy;
    for (final Offset p in points) {
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  static List<Offset> _circlePoints(Offset center, double radius) {
    const int segments = 24;
    final List<Offset> points = <Offset>[];
    for (int i = 0; i < segments; i++) {
      final double angle = 2 * math.pi * i / segments;
      points.add(Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      ));
    }
    points.add(points.first);
    return points;
  }

  /// Orders corners counter-clockwise around their centroid (painter-safe).
  static List<Offset> _orderByAngle(List<Offset> corners) {
    final Offset centroid = _centroid(corners);
    final List<Offset> sorted = List<Offset>.of(corners)
      ..sort((a, b) {
        final double angleA = math.atan2(a.dy - centroid.dy, a.dx - centroid.dx);
        final double angleB = math.atan2(b.dy - centroid.dy, b.dx - centroid.dx);
        return angleA.compareTo(angleB);
      });
    return sorted;
  }

  static bool _isRectangle(List<Offset> corners) {
    final List<Offset> ordered = _orderByAngle(corners);
    const double tolerance = 12 * math.pi / 180; // ~12 degrees
    for (int i = 0; i < 4; i++) {
      final Offset a = ordered[i];
      final Offset b = ordered[(i + 1) % 4];
      final Offset c = ordered[(i + 2) % 4];
      final Offset ab = b - a;
      final Offset bc = c - b;
      if (ab.distanceSquared == 0 || bc.distanceSquared == 0) return false;
      final double dot = ab.dx * bc.dx + ab.dy * bc.dy;
      final double cos = dot / (ab.distance * bc.distance);
      final double angle = math.acos((cos).clamp(-1.0, 1.0));
      if ((angle - math.pi / 2).abs() > tolerance) return false;
    }
    return true;
  }

  /// Douglas-Peucker polyline simplification (iterative, index-based).
  static List<Offset> _simplify(List<Offset> points, {required double tolerance}) {
    if (points.length <= 2) return List<Offset>.of(points);
    final List<int> keep = <int>[0, points.length - 1];
    final List<(int, int)> stack = <(int, int)>[(0, points.length - 1)];
    while (stack.isNotEmpty) {
      final (int start, int end) = stack.removeLast();
      double maxDist = 0;
      int index = -1;
      for (int i = start + 1; i < end; i++) {
        final double dist =
            _pointToSegmentDistance(points[i], points[start], points[end]);
        if (dist > maxDist) {
          maxDist = dist;
          index = i;
        }
      }
      if (maxDist > tolerance && index != -1) {
        keep.add(index);
        stack.add((start, index));
        stack.add((index, end));
      }
    }
    keep.sort();
    return keep.map((i) => points[i]).toList();
  }

  static double _pointToSegmentDistance(Offset p, Offset a, Offset b) {
    final double lenSq = (b - a).distanceSquared;
    if (lenSq == 0) return (p - a).distance;
    final double t = (((p.dx - a.dx) * (b.dx - a.dx)) + ((p.dy - a.dy) * (b.dy - a.dy))) / lenSq;
    final double clamped = t.clamp(0.0, 1.0);
    final Offset projection = Offset(
      a.dx + clamped * (b.dx - a.dx),
      a.dy + clamped * (b.dy - a.dy),
    );
    return (p - projection).distance;
  }
}
