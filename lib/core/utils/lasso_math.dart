import 'dart:math' as math;
import 'dart:ui';

/// Geometry helpers for the Advanced Lasso tool (PLAN.md Section 1 -
/// lasso_math.dart, implemented for Phase 5).
class LassoMath {
  LassoMath._();

  /// Ray-casting point-in-polygon test for a lasso selection path.
  static bool containsPoint(List<Offset> polygon, Offset point) {
    if (polygon.length < 3) return false;
    bool inside = false;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      final Offset a = polygon[i];
      final Offset b = polygon[j];
      final bool intersects = ((a.dy > point.dy) != (b.dy > point.dy)) &&
          (point.dx < (b.dx - a.dx) * (point.dy - a.dy) / (b.dy - a.dy) + a.dx);
      if (intersects) inside = !inside;
    }
    return inside;
  }

  /// Tight bounding box of the given points (or `Offset.zero` rect if empty).
  static Rect boundingBox(List<Offset> points) {
    if (points.isEmpty) return Rect.zero;
    double minX = points.first.dx, maxX = points.first.dx;
    double minY = points.first.dy, maxY = points.first.dy;
    for (final Offset p in points) {
      if (p.dx < minX) minX = p.dx;
      if (p.dx > maxX) maxX = p.dx;
      if (p.dy < minY) minY = p.dy;
      if (p.dy > maxY) maxY = p.dy;
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  /// Squared distance from [point] to segment [a]-[b].
  static double distanceToSegmentSquared(Offset point, Offset a, Offset b) {
    final double dx = b.dx - a.dx;
    final double dy = b.dy - a.dy;
    final double lengthSq = dx * dx + dy * dy;
    if (lengthSq == 0) return (point - a).distanceSquared;
    double t = ((point.dx - a.dx) * dx + (point.dy - a.dy) * dy) / lengthSq;
    t = t.clamp(0.0, 1.0);
    final Offset projection = Offset(a.dx + t * dx, a.dy + t * dy);
    return (point - projection).distanceSquared;
  }

  /// True when [point] is within [tolerance] px of the polyline [polyline].
  static bool nearPolyline(List<Offset> polyline, Offset point, double tolerance) {
    if (polyline.isEmpty) return false;
    final double toleranceSq = tolerance * tolerance;
    for (int i = 0; i < polyline.length - 1; i++) {
      if (distanceToSegmentSquared(point, polyline[i], polyline[i + 1]) <= toleranceSq) {
        return true;
      }
    }
    // Closed loop: check the closing segment too.
    if (polyline.length > 2 &&
        distanceToSegmentSquared(point, polyline.last, polyline.first) <= toleranceSq) {
      return true;
    }
    return false;
  }

  /// Convex-hull area (shoelace formula); useful for lasso hit testing.
  static double polygonArea(List<Offset> polygon) {
    if (polygon.length < 3) return 0;
    double sum = 0;
    for (int i = 0, j = polygon.length - 1; i < polygon.length; j = i++) {
      sum += (polygon[j].dx * polygon[i].dy) - (polygon[i].dx * polygon[j].dy);
    }
    return math.max(0, sum.abs() / 2);
  }
}
