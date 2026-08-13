import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../data/models/stroke_model.dart';

/// Paints page strokes with per-pen-type styles (PLAN.md Phase 3):
/// ballpoint / fountain (ink bleed) / brushCalligraphy (pressure width) /
/// neonGlow (shadow blur) / pencil / highlighter, plus snapped perfect shapes
/// (Phase 5), lasso selection outlines, and audio-sync illumination (Phase 6).
class StrokePainter extends CustomPainter {
  StrokePainter({
    required this.strokes,
    this.pendingStroke,
    this.selectedStrokeIds = const <String>{},
    this.dimmedStrokeIds = const <String>{},
    this.selectionColor = const Color(0xFF3D5A80),
  });

  final List<StrokeModel> strokes;
  final StrokeModel? pendingStroke;
  final Set<String> selectedStrokeIds;

  /// Strokes still "hidden" during audio playback (illuminate in sync).
  final Set<String> dimmedStrokeIds;

  final Color selectionColor;

  @override
  void paint(Canvas canvas, Size size) {
    for (final stroke in strokes) {
      final bool dimmed = dimmedStrokeIds.contains(stroke.id);
      final bool selected = selectedStrokeIds.contains(stroke.id);
      _paintStroke(canvas, stroke, dimmed ? 0.22 : 1.0);
      if (selected) _paintSelectionOutline(canvas, stroke);
    }
    if (pendingStroke != null) {
      _paintStroke(canvas, pendingStroke!, 1.0);
    }
  }

  // ---------------------------------------------------------------------------
  // Stroke rendering
  // ---------------------------------------------------------------------------
  void _paintStroke(Canvas canvas, StrokeModel stroke, double opacity) {
    final Color ink = Color(stroke.colorValue);
    if (stroke.shape != null) {
      _paintShape(canvas, stroke, ink, opacity);
      return;
    }
    if (stroke.points.length < 2) return;

    switch (stroke.pen) {
      case PenType.ballpoint:
        _paintPath(canvas, stroke, ink, opacity, width: stroke.thickness);
      case PenType.fountain:
        // Ink bleed: a soft translucent underlay, then the crisp core.
        _paintPath(canvas, stroke, ink, opacity * 0.18,
            width: stroke.thickness * 3.2);
        _paintPath(canvas, stroke, ink, opacity, width: stroke.thickness);
      case PenType.brushCalligraphy:
        _paintPressurePath(canvas, stroke, ink, opacity);
      case PenType.neonGlow:
        // Outer glow via MaskFilter blur + bright core.
        _paintPath(canvas, stroke, ink, opacity * 0.55,
            width: stroke.thickness * 2.6,
            maskFilter: MaskFilter.blur(BlurStyle.normal, 8));
        _paintPath(canvas, stroke, ink, opacity, width: stroke.thickness * 0.7);
      case PenType.pencil:
        // Graphite: soft double-pass for a rough pencil feel.
        _paintPath(canvas, stroke, ink, opacity * 0.7, width: stroke.thickness);
        _paintPath(canvas, stroke, ink, opacity * 0.25,
            width: stroke.thickness * 1.6);
      case PenType.highlighter:
        _paintPath(canvas, stroke, ink, opacity * 0.35,
            width: stroke.thickness, strokeCap: StrokeCap.butt);
    }
  }

  void _paintPath(
    Canvas canvas,
    StrokeModel stroke,
    Color ink,
    double opacity, {
    required double width,
    StrokeCap strokeCap = StrokeCap.round,
    MaskFilter? maskFilter,
  }) {
    final Paint paint = Paint()
      ..color = ink.withValues(alpha: opacity)
      ..strokeWidth = math.max(0.6, width)
      ..strokeCap = strokeCap
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true
      ..maskFilter = maskFilter;
    canvas.drawPath(_strokePath(stroke.points), paint);
  }

  /// Variable-width path driven by per-point pressure (brush calligraphy).
  void _paintPressurePath(Canvas canvas, StrokeModel stroke, Color ink, double opacity) {
    final List<StrokePoint> points = stroke.points;
    for (int i = 1; i < points.length; i++) {
      final StrokePoint a = points[i - 1];
      final StrokePoint b = points[i];
      final double width = stroke.thickness * (0.45 + 1.05 * b.pressure);
      final Paint paint = Paint()
        ..color = ink.withValues(alpha: opacity)
        ..strokeWidth = math.max(0.6, width)
        ..strokeCap = StrokeCap.round
        ..isAntiAlias = true;
      canvas.drawLine(Offset(a.x, a.y), Offset(b.x, b.y), paint);
    }
  }

  Path _strokePath(List<StrokePoint> points) {
    final Path path = Path();
    for (int i = 0; i < points.length; i++) {
      final Offset p = Offset(points[i].x, points[i].y);
      if (i == 0) {
        path.moveTo(p.dx, p.dy);
      } else {
        path.lineTo(p.dx, p.dy);
      }
    }
    return path;
  }

  // ---------------------------------------------------------------------------
  // Snapped shapes (Phase 5)
  // ---------------------------------------------------------------------------
  void _paintShape(Canvas canvas, StrokeModel stroke, Color ink, double opacity) {
    final List<Offset> pts = stroke.points
        .map((p) => Offset(p.x, p.y))
        .toList();
    if (pts.length < 2) return;

    final Rect bounds = _bounds(pts);
    final Paint fill = Paint()
      ..color = ink.withValues(alpha: opacity * 0.25)
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final Paint strokePaint = Paint()
      ..color = ink.withValues(alpha: opacity)
      ..strokeWidth = math.max(1, stroke.thickness)
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;

    switch (stroke.shape) {
      case ShapeType.line:
        canvas.drawLine(pts.first, pts.last, strokePaint);
      case ShapeType.circle:
        final Offset center = bounds.center;
        final double radius = math.max(bounds.width, bounds.height) / 2;
        if (stroke.fillColorValue != null) {
          canvas.drawCircle(center, radius, fill..color = Color(stroke.fillColorValue!).withValues(alpha: opacity * 0.8));
        }
        canvas.drawCircle(center, radius, strokePaint);
      case ShapeType.rectangle:
        final Path path = Path()
          ..addRRect(RRect.fromRectAndRadius(bounds, const Radius.circular(0)));
        if (stroke.fillColorValue != null) {
          canvas.drawPath(path, fill..color = Color(stroke.fillColorValue!).withValues(alpha: opacity * 0.8));
        }
        canvas.drawPath(path, strokePaint);
      case ShapeType.polygon:
        final Path path = _polygonPath(pts);
        if (stroke.fillColorValue != null) {
          canvas.drawPath(path, fill..color = Color(stroke.fillColorValue!).withValues(alpha: opacity * 0.8));
        }
        canvas.drawPath(path, strokePaint);
      case null:
        break;
    }
  }

  Path _polygonPath(List<Offset> pts) {
    final Path path = Path();
    for (int i = 0; i < pts.length; i++) {
      if (i == 0) {
        path.moveTo(pts[i].dx, pts[i].dy);
      } else {
        path.lineTo(pts[i].dx, pts[i].dy);
      }
    }
    path.close();
    return path;
  }

  Rect _bounds(List<Offset> pts) {
    double minX = pts.first.dx, maxX = pts.first.dx;
    double minY = pts.first.dy, maxY = pts.first.dy;
    for (final Offset p in pts) {
      minX = math.min(minX, p.dx);
      maxX = math.max(maxX, p.dx);
      minY = math.min(minY, p.dy);
      maxY = math.max(maxY, p.dy);
    }
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  // ---------------------------------------------------------------------------
  // Selection outline (dashed bounding box)
  // ---------------------------------------------------------------------------
  void _paintSelectionOutline(Canvas canvas, StrokeModel stroke) {
    final List<Offset> pts = stroke.points.map((p) => Offset(p.x, p.y)).toList();
    if (pts.isEmpty) return;
    final Rect bounds = _bounds(pts).inflate(6);
    final Paint paint = Paint()
      ..color = selectionColor.withValues(alpha: 0.9)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke
      ..isAntiAlias = true;
    _drawDashedRect(canvas, bounds, paint, dash: 6, gap: 4);
  }

  void _drawDashedRect(Canvas canvas, Rect rect, Paint paint,
      {required double dash, required double gap}) {
    const double inset = 3;
    final List<Offset> corners = <Offset>[
      Offset(rect.left + inset, rect.top + inset),
      Offset(rect.right - inset, rect.top + inset),
      Offset(rect.right - inset, rect.bottom - inset),
      Offset(rect.left + inset, rect.bottom - inset),
    ];
    for (int i = 0; i < 4; i++) {
      _drawDashedLine(canvas, corners[i], corners[(i + 1) % 4], paint, dash: dash, gap: gap);
    }
  }

  void _drawDashedLine(Canvas canvas, Offset a, Offset b, Paint paint,
      {required double dash, required double gap}) {
    final double length = (b - a).distance;
    if (length == 0) return;
    final Offset direction = (b - a) / length;
    double travelled = 0;
    while (travelled < length) {
      final double end = math.min(travelled + dash, length);
      canvas.drawLine(a + direction * travelled, a + direction * end, paint);
      travelled += dash + gap;
    }
  }

  @override
  bool shouldRepaint(StrokePainter oldDelegate) =>
      oldDelegate.strokes != strokes ||
      oldDelegate.pendingStroke != pendingStroke ||
      oldDelegate.selectedStrokeIds != selectedStrokeIds ||
      oldDelegate.dimmedStrokeIds != dimmedStrokeIds ||
      oldDelegate.selectionColor != selectionColor;
}
