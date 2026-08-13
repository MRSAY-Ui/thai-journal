import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/models/paper_template_model.dart';

/// Renders the paper template + 3% texture overlay + edge shadow
/// (PLAN.md Phase 4). The painter only depends on [PaperTemplateModel] so the
/// canvas strokes never rebuild when the paper changes (paperProvider).
class PaperPainter extends CustomPainter {
  PaperPainter({required this.template, this.seed = 7});

  final PaperTemplateModel template;
  final int seed;

  // ---------------------------------------------------------------------------
  // Bundled paper-fiber texture (assets/textures/paper-grain.png), loaded once.
  // Purely additive: rendering falls back to the procedural speckle until the
  // image is available (and forever if the asset is ever missing).
  // ---------------------------------------------------------------------------
  static ui.Image? _grain;
  static bool _grainRequested = false;

  /// Fire-and-forget warm-up (called from main) so paints after startup already
  /// use the real fiber texture. Never throws; failure keeps the fallback.
  static Future<void> warmUpPaperTexture() async {
    if (_grain != null || _grainRequested) return;
    _grainRequested = true;
    try {
      final ByteData data =
          await rootBundle.load('assets/textures/paper-grain.png');
      final ui.Codec codec =
          await ui.instantiateImageCodec(data.buffer.asUint8List());
      final ui.FrameInfo frame = await codec.getNextFrame();
      _grain = frame.image;
    } catch (_) {
      _grain = null; // keep the procedural speckle fallback
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final _Palette palette = _paletteFor(template.type);
    final Paint fill = Paint()..color = palette.paper;
    canvas.drawRect(Offset.zero & size, fill);

    final Paint line = Paint()
      ..color = palette.line
      ..strokeWidth = 1.0;

    // ---- Template guides ----------------------------------------------------
    // Variant templates (wide/small/weekly) share a wire `type` with their
    // base template, so check the id first, then fall back to the type.
    switch (template.id) {
      case 'paper_lined_wide':
        _horizontalLines(canvas, size, line, spacing: 52);
        break;
      case 'paper_grid_small':
        _grid(canvas, size, line, spacing: 24);
        break;
      case 'paper_planner_weekly':
        _plannerWeekly(canvas, size, line);
        break;
      default:
        switch (template.type) {
          case 'blank':
            break;
          case 'lined':
            _horizontalLines(canvas, size, line, spacing: 38);
            break;
          case 'grid':
            _grid(canvas, size, line, spacing: 34);
            break;
          case 'dot':
            _dots(canvas, size, palette.line, spacing: 26);
            break;
          case 'eyeCare':
            _horizontalLines(canvas, size, line, spacing: 40, color: palette.line);
            break;
          case 'dark':
            _grid(canvas, size, line, spacing: 40);
            break;
          case 'cornell':
            _cornell(canvas, size, line);
            break;
          case 'music':
            _musicStaffs(canvas, size, line);
            break;
          case 'engineering':
            _isometricGrid(canvas, size, line);
            break;
          case 'vocab':
            _vocabColumns(canvas, size, line);
            break;
          case 'planner':
            _planner(canvas, size, line);
            break;
          case 'decorative':
            _decorative(canvas, size, line);
            break;
        }
    }

    // ---- Paper texture overlay (~3% opacity) -------------------------------
    _drawTexture(canvas, size, palette.texture);

    // ---- Edge shadow --------------------------------------------------------
    _drawEdgeShadow(canvas, size);
  }

  // ---------------------------------------------------------------------------
  // Palette per template type
  // ---------------------------------------------------------------------------
  static _Palette _paletteFor(String type) {
    switch (type) {
      case 'dark':
        return const _Palette(
          paper: Color(0xFF26262A),
          line: Color(0x29FFFFFF),
          texture: Color(0x14FFFFFF),
        );
      case 'eyeCare':
        return const _Palette(
          paper: Color(0xFFE8F0E0),
          line: Color(0x334A7A4A),
          texture: Color(0x0A000000),
        );
      default:
        return const _Palette(
          paper: Color(0xFFFDF9EF),
          line: Color(0x26000000),
          texture: Color(0x0A000000),
        );
    }
  }

  // ---------------------------------------------------------------------------
  // Template painters
  // ---------------------------------------------------------------------------
  void _horizontalLines(Canvas canvas, Size size, Paint line,
      {required double spacing, Color? color}) {
    final Paint paint = color == null ? line : (Paint()..color = color);
    for (double y = spacing; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  void _grid(Canvas canvas, Size size, Paint line, {required double spacing}) {
    for (double x = spacing; x < size.width; x += spacing) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), line);
    }
    for (double y = spacing; y < size.height; y += spacing) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
    }
  }

  void _dots(Canvas canvas, Size size, Color color, {required double spacing}) {
    final Paint dot = Paint()..color = color;
    for (double x = spacing / 2; x < size.width; x += spacing) {
      for (double y = spacing / 2; y < size.height; y += spacing) {
        canvas.drawCircle(Offset(x, y), 1.2, dot);
      }
    }
  }

  /// Cornell: header band, left cue column, bottom summary box.
  void _cornell(Canvas canvas, Size size, Paint line) {
    final double header = size.height * 0.12;
    final double cue = size.width * 0.28;
    final double summary = size.height * 0.14;
    canvas.drawLine(Offset(0, header), Offset(size.width, header), line);
    canvas.drawLine(Offset(cue, header), Offset(cue, size.height - summary), line);
    canvas.drawRect(
      Rect.fromLTRB(0, size.height - summary, size.width, size.height),
      Paint()
        ..color = line.color
        ..style = PaintingStyle.stroke,
    );
  }

  /// Music: 5-line staffs repeated down the page.
  void _musicStaffs(Canvas canvas, Size size, Paint line) {
    const double staffGap = 8;
    const double staffHeight = staffGap * 4;
    for (double top = 48; top < size.height; top += staffHeight + 64) {
      for (int i = 0; i < 5; i++) {
        final double y = top + i * staffGap;
        if (y > size.height) break;
        canvas.drawLine(Offset(0, y), Offset(size.width, y), line);
      }
    }
  }

  /// Engineering: isometric grid (diamonds).
  void _isometricGrid(Canvas canvas, Size size, Paint line) {
    const double cell = 48;
    for (double x = -size.height; x < size.width + size.height; x += cell * 2) {
      canvas.drawLine(Offset(x, 0), Offset(x + size.height, size.height), line);
      canvas.drawLine(Offset(x + cell, 0), Offset(x + cell - size.height, size.height), line);
    }
  }

  /// Vocab: two columns for term/meaning.
  void _vocabColumns(Canvas canvas, Size size, Paint line) {
    final double mid = size.width / 2;
    canvas.drawLine(Offset(mid, 0), Offset(mid, size.height), line);
    _horizontalLines(canvas, size, line, spacing: 56);
  }

  /// Planner: time column + hour rows.
  void _planner(Canvas canvas, Size size, Paint line) {
    const double timeColumn = 72;
    canvas.drawLine(Offset(timeColumn, 0), Offset(timeColumn, size.height), line);
    _horizontalLines(canvas, size, line, spacing: 72);
  }

  /// Weekly planner: 7 columns + day header row.
  void _plannerWeekly(Canvas canvas, Size size, Paint line) {
    final double column = size.width / 7;
    for (int i = 1; i < 7; i++) {
      canvas.drawLine(Offset(column * i, 0), Offset(column * i, size.height), line);
    }
    canvas.drawLine(Offset(0, 44), Offset(size.width, 44), line);
    _horizontalLines(canvas, size, line, spacing: 110, color: line.color.withValues(alpha: 0.5));
  }

  /// Decorative: soft corner flourishes (rounded rings + dots).
  void _decorative(Canvas canvas, Size size, Paint line) {
    final Paint flourish = Paint()
      ..color = line.color.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    const double inset = 28;
    final List<Offset> corners = <Offset>[
      Offset(inset, inset),
      Offset(size.width - inset, inset),
      Offset(inset, size.height - inset),
      Offset(size.width - inset, size.height - inset),
    ];
    for (final corner in corners) {
      canvas.drawCircle(corner, 14, flourish);
      canvas.drawCircle(corner, 3, Paint()..color = line.color);
    }
  }

  // ---------------------------------------------------------------------------
  // Texture overlay (~3% opacity)
  // ---------------------------------------------------------------------------
  void _drawTexture(Canvas canvas, Size size, Color textureColor) {
    final ui.Image? grain = _grain;
    if (grain != null) {
      // Tile the seamless grain image, tinted with the palette's texture color.
      // The PNG's alpha channel encodes the fiber noise; BlendMode.modulate
      // multiplies it by the palette alpha (0x0A ~4% light / 0x14 ~8% dark) so
      // one asset serves every template palette at the intended subtlety.
      final Paint tile = Paint()
        ..colorFilter = ColorFilter.mode(textureColor, BlendMode.modulate)
        ..filterQuality = FilterQuality.low;
      final double tw = grain.width.toDouble();
      final double th = grain.height.toDouble();
      for (double y = 0; y < size.height; y += th) {
        for (double x = 0; x < size.width; x += tw) {
          canvas.drawImage(grain, Offset(x, y), tile);
        }
      }
      return;
    }
    // Procedural speckle fallback (~3% opacity).
    final math.Random rng = math.Random(seed);
    final Paint stroke = Paint()
      ..color = textureColor
      ..strokeWidth = 0.8
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < (size.width * size.height) ~/ 900; i++) {
      final double x = rng.nextDouble() * size.width;
      final double y = rng.nextDouble() * size.height;
      canvas.drawLine(
        Offset(x, y),
        Offset(x + 6 + rng.nextDouble() * 10, y + rng.nextDouble() * 2),
        stroke,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Edge shadow
  // ---------------------------------------------------------------------------
  void _drawEdgeShadow(Canvas canvas, Size size) {
    const double depth = 14;
    final Paint shadow = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: <Color>[
          const Color(0x12000000),
          const Color(0x00000000),
        ],
      ).createShader(Rect.fromLTWH(0, 0, size.width, depth));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, depth), shadow);
    canvas.drawRect(
      Rect.fromLTWH(0, size.height - depth, size.width, depth),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[
            const Color(0x12000000),
            const Color(0x00000000),
          ],
        ).createShader(Rect.fromLTWH(0, size.height - depth, size.width, depth)),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, depth, size.height),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: <Color>[
            const Color(0x12000000),
            const Color(0x00000000),
          ],
        ).createShader(Rect.fromLTWH(0, 0, depth, size.height)),
    );
  }

  @override
  bool shouldRepaint(PaperPainter oldDelegate) =>
      oldDelegate.template.type != template.type || oldDelegate.seed != seed;
}

class _Palette {
  final Color paper;
  final Color line;
  final Color texture;

  const _Palette({required this.paper, required this.line, required this.texture});
}
