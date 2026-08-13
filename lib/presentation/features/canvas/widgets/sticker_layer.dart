import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../data/models/sticker_instance_model.dart';

/// Decodes a sticker's `assetPath` into a visual:
/// - `emoji:<char>`    -> big emoji text (built-in packs, offline)
/// - `washi:<#RRGGBB>` -> translucent washi tape strip
/// - `frame:<#RRGGBB>` -> decorative page frame
class StickerVisual {
  const StickerVisual._();

  static Color? colorFrom(String assetPath) {
    final int hashIndex = assetPath.lastIndexOf('#');
    if (hashIndex < 0) return null;
    final String hex = assetPath.substring(hashIndex + 1);
    if (hex.length != 6) return null;
    final int? value = int.tryParse(hex, radix: 16);
    if (value == null) return null;
    return Color(0xFF000000 | value);
  }
}

/// Renders all page stickers and handles their gestures (PLAN.md Phase 6:
/// unlimited free placement with drag / scale / rotation).
///
/// The layer lives INSIDE the canvas Transform, so gesture deltas are already
/// in world units - [onMove] receives world deltas and [onTransform] receives
/// absolute scale/rotation values.
class StickerLayer extends StatelessWidget {
  const StickerLayer({
    super.key,
    required this.stickers,
    required this.pageSize,
    required this.selectedId,
    required this.onSelect,
    required this.onMove,
    required this.onTransform,
    required this.onDelete,
  });

  final List<StickerInstanceModel> stickers;

  /// Page size in world units - frames span the whole page.
  final Size pageSize;

  final String? selectedId;
  final void Function(String id) onSelect;
  final void Function(String id, Offset worldDelta) onMove;
  final void Function(String id, double scale, double rotation) onTransform;
  final void Function(String id) onDelete;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        for (final sticker in stickers)
          Positioned(
            left: sticker.x,
            top: sticker.y,
            child: Transform.rotate(
              angle: sticker.rotation,
              child: Transform.scale(
                scale: sticker.scale,
                child: _StickerItem(
                  sticker: sticker,
                  pageSize: pageSize,
                  selected: sticker.id == selectedId,
                  onTap: () => onSelect(sticker.id),
                  onMove: (delta) => onMove(sticker.id, delta),
                  onTransform: (scale, rotation) =>
                      onTransform(sticker.id, scale, rotation),
                  onDelete: () => onDelete(sticker.id),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StickerItem extends StatefulWidget {
  const _StickerItem({
    required this.sticker,
    required this.pageSize,
    required this.selected,
    required this.onTap,
    required this.onMove,
    required this.onTransform,
    required this.onDelete,
  });

  final StickerInstanceModel sticker;
  final Size pageSize;
  final bool selected;
  final VoidCallback onTap;
  final void Function(Offset worldDelta) onMove;
  final void Function(double scale, double rotation) onTransform;
  final VoidCallback onDelete;

  @override
  State<_StickerItem> createState() => _StickerItemState();
}

class _StickerItemState extends State<_StickerItem> {
  double _gestureStartScale = 1.0;
  double _gestureStartRotation = 0.0;

  @override
  Widget build(BuildContext context) {
    final Widget visual = _buildVisual();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onScaleStart: (details) {
        widget.onTap();
        _gestureStartScale = widget.sticker.scale;
        _gestureStartRotation = widget.sticker.rotation;
      },
      onScaleUpdate: (details) {
        if (details.pointerCount >= 2) {
          // Absolute values: start * relative gesture delta.
          widget.onTransform(
            _gestureStartScale * details.scale,
            _gestureStartRotation + details.rotation,
          );
        } else if (details.focalPointDelta != Offset.zero) {
          // Deltas are already in world units inside the canvas Transform.
          widget.onMove(details.focalPointDelta);
        }
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          visual,
          if (widget.selected)
            Positioned(
              top: -12,
              right: -12,
              child: GestureDetector(
                onTap: widget.onDelete,
                child: Container(
                  width: 24,
                  height: 24,
                  decoration: const BoxDecoration(
                    color: Colors.redAccent,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.close, size: 14, color: Colors.white),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVisual() {
    final String assetPath = widget.sticker.assetPath;
    final Color? color = StickerVisual.colorFrom(assetPath);
    switch (widget.sticker.type) {
      case 'frame':
        return SizedBox(
          width: widget.pageSize.width,
          height: widget.pageSize.height,
          child: CustomPaint(
            painter: _FramePainter(color: color ?? const Color(0xFFF2CC8F)),
          ),
        );
      case 'washi':
        return CustomPaint(
          size: const Size(150, 34),
          painter: _WashiPainter(
            color: (color ?? const Color(0xFF8ECAE6)).withValues(alpha: 0.75),
          ),
        );
      default:
        if (assetPath.startsWith('emoji:')) {
          return SizedBox(
            width: 56,
            height: 56,
            child: Center(
              child: Text(
                assetPath.substring(6),
                style: const TextStyle(fontSize: 44, height: 1),
              ),
            ),
          );
        }
        // Unknown asset - render a placeholder tile.
        return Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            color: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Icon(Icons.image_outlined, color: Colors.grey),
        );
    }
  }
}

/// Serrated washi tape strip (drawn with a zigzag edge).
class _WashiPainter extends CustomPainter {
  const _WashiPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const double tooth = 6;
    final Path path = Path()..moveTo(0, 0);
    for (double x = 0; x <= size.width; x += tooth) {
      path.lineTo(x, (x / tooth).roundToDouble() % 2 == 0 ? tooth : 0);
    }
    path.lineTo(size.width, size.height);
    for (double x = size.width; x >= 0; x -= tooth) {
      path.lineTo(x, size.height - ((x / tooth).roundToDouble() % 2 == 0 ? tooth : 0));
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(_WashiPainter oldDelegate) => oldDelegate.color != color;
}

/// Decorative page frame (rounded corners + inner hairline).
class _FramePainter extends CustomPainter {
  const _FramePainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final Rect outer = Offset.zero & size;
    final RRect outerRRect = RRect.fromRectAndRadius(outer, const Radius.circular(16));
    final Paint fill = Paint()..color = color.withValues(alpha: 0.10);
    canvas.drawRRect(outerRRect, fill);
    final Paint border = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..isAntiAlias = true;
    canvas.drawRRect(outerRRect, border);
    final Paint inner = Paint()
      ..color = color.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(outer.deflate(14), const Radius.circular(10)),
      inner,
    );
  }

  @override
  bool shouldRepaint(_FramePainter oldDelegate) => oldDelegate.color != color;
}

/// Builds a bounding circle/rect for sticker hit areas (used by tests).
Rect stickerBounds(StickerInstanceModel sticker, Size pageSize) {
  final Size size = sticker.type == 'frame'
      ? pageSize
      : (sticker.type == 'washi' ? const Size(150, 34) : const Size(56, 56));
  final double w = size.width * sticker.scale;
  final double h = size.height * sticker.scale;
  return Rect.fromCenter(
    center: Offset(sticker.x + w / 2, sticker.y + h / 2),
    width: math.max(w, 1),
    height: math.max(h, 1),
  );
}
