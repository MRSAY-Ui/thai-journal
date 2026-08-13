import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../data/models/book_cover_model.dart';

/// Playful cover palette swatches (Phase 2 "playful colorful UI").
const List<int> kCoverColorSwatches = <int>[
  0xFFF5EFE6, // cream
  0xFFE07A5F, // terracotta
  0xFFF2CC8F, // amber
  0xFF81B29A, // sage
  0xFF3D5A80, // navy
  0xFFFFB3C1, // blush
  0xFFC3B1E1, // lilac
  0xFF8ECAE6, // sky
];

/// The 3D notebook cover (PLAN.md Phase 2):
/// 3 stacked layers (back cover, page edges, front face) + soft shadow
/// (0 8px 24px) + procedural texture + optional banner + title rendered in
/// the cover's font (Mali / Itim / Charm).
class BookCover3D extends StatelessWidget {
  const BookCover3D({
    super.key,
    required this.cover,
    required this.titleTh,
    this.onTap,
    this.onLongPress,
    this.seed = 0,
    this.borderRadius = 14,
  });

  final BookCoverModel cover;
  final String titleTh;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final int seed;
  final double borderRadius;

  /// Page-edge / spine thickness in logical pixels.
  static const double _depth = 6;

  @override
  Widget build(BuildContext context) {
    final Color base = Color(cover.baseColor);
    final Color ink = _isLight(base) ? const Color(0xFF3B2F2F) : Colors.white;

    return Semantics(
      label: titleTh,
      button: onTap != null,
      child: _PressScale(
        onTap: onTap,
        onLongPress: onLongPress,
        child: Stack(
          children: [
            // Layer 1: back cover (darkened, shifted down-right).
            Positioned(
              left: _depth * 1.5,
              top: _depth,
              right: 0,
              bottom: -_depth,
              child: _CoverSurface(
                color: _darken(base, 0.55),
                borderRadius: borderRadius,
                seed: seed,
              ),
            ),
            // Layer 2: page edges (white strip).
            Positioned(
              left: _depth * 0.75,
              top: _depth * 0.5,
              right: 0,
              bottom: -_depth * 0.5,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F3EA),
                  borderRadius: BorderRadius.circular(borderRadius * 0.8),
                ),
              ),
            ),
            // Layer 3: front face (texture + banner + title).
            Positioned.fill(
              child: _CoverSurface(
                color: base,
                borderRadius: borderRadius,
                seed: seed,
                child: _CoverContent(cover: cover, titleTh: titleTh, ink: ink),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static bool _isLight(Color color) =>
      color.computeLuminance() > 0.45;

  static Color _darken(Color color, double amount) =>
      Color.lerp(color, Colors.black, amount)!;
}

/// Front-face content: texture already painted by [_CoverSurface]; this adds
/// the banner strip + title positioned per [BookCoverModel.bannerStyle].
class _CoverContent extends StatelessWidget {
  const _CoverContent({
    required this.cover,
    required this.titleTh,
    required this.ink,
  });

  final BookCoverModel cover;
  final String titleTh;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final Alignment alignment = switch (cover.bannerStyle) {
      'top' => Alignment.topCenter,
      'bottom' => Alignment.bottomCenter,
      _ => Alignment.center,
    };

    return Padding(
      padding: const EdgeInsets.all(10),
      child: Align(
        alignment: alignment,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (cover.bannerStyle != 'none')
              Container(
                height: 18,
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.28),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 140),
                child: Text(
                  titleTh.isEmpty ? ' ' : titleTh,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontFamily: cover.titleFont,
                    fontSize: 17,
                    height: 1.15,
                    fontWeight: FontWeight.w600,
                    color: ink,
                    shadows: const [
                      Shadow(
                        color: Color(0x33000000),
                        blurRadius: 4,
                        offset: Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Paints the base color + procedural texture (kraft / linen / blackboard).
class _CoverSurface extends StatelessWidget {
  const _CoverSurface({
    required this.color,
    required this.borderRadius,
    required this.seed,
    this.child,
  });

  final Color color;
  final double borderRadius;
  final int seed;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          boxShadow: AppConstants.bookCoverShadow,
        ),
        child: CustomPaint(
          painter: CoverTexturePainter(color: color, seed: seed),
          child: child,
        ),
      ),
    );
  }
}

/// Procedural cover textures (no image assets needed until Phase 7 bundles
/// book-cover-textures). Deterministic per [seed] so covers look stable.
class CoverTexturePainter extends CustomPainter {
  CoverTexturePainter({required this.color, required this.seed});

  final Color color;
  final int seed;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = color);
    final math.Random rng = math.Random(seed);
    final bool dark = color.computeLuminance() < 0.35;

    // Thin highlight / shadow strokes to give the paper body.
    final Paint stroke = Paint()
      ..strokeWidth = 1
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < (size.width * 0.9).round(); i++) {
      final double y = rng.nextDouble() * size.height;
      final double x = rng.nextDouble() * size.width;
      final bool highlight = rng.nextBool();
      stroke.color = (dark ? Colors.white : Colors.black).withValues(
        alpha: (0.015 + rng.nextDouble() * 0.03),
      );
      if (highlight) {
        canvas.drawLine(Offset(x, y), Offset(x + 14 + rng.nextDouble() * 10, y), stroke);
      }
    }
  }

  @override
  bool shouldRepaint(CoverTexturePainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.seed != seed;
}

/// Apple-style press micro-interaction: scale(0.95) while pressed
/// (DESIGN.md button-primary-active).
class _PressScale extends StatefulWidget {
  const _PressScale({
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? 0.95 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: widget.child,
      ),
    );
  }
}
