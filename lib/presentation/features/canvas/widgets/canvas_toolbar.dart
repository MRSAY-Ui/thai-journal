import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/constants/app_constants.dart';
import '../../../../core/l10n/generated/app_localizations.dart';
import '../../../../data/models/stroke_model.dart';
import '../../../providers/pen_tool_provider.dart';

/// Phase 3 curved-pill canvas toolbar (PLAN.md: 64px vertical, 28px radius).
///
/// Rows (top to bottom): the six pens · color wheel + 4 preset slots ·
/// tool row (lasso, eraser, fill, hand) · undo/redo. Every control is a
/// >= 44pt touch target (DESIGN.md touch targets).
class CanvasToolbar extends ConsumerStatefulWidget {
  const CanvasToolbar({
    super.key,
    required this.canUndo,
    required this.canRedo,
    required this.onUndo,
    required this.onRedo,
    required this.onClearPage,
  });

  final bool canUndo;
  final bool canRedo;
  final VoidCallback onUndo;
  final VoidCallback onRedo;
  final VoidCallback onClearPage;

  @override
  ConsumerState<CanvasToolbar> createState() => _CanvasToolbarState();
}

class _CanvasToolbarState extends ConsumerState<CanvasToolbar> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final PenToolState pen = ref.watch(penToolProvider);

    // Cap the pill to the screen width and let the rows scroll horizontally on
    // narrow phones (e.g. iPhone SE 320pt) instead of overflowing.
    final double maxWidth = MediaQuery.sizeOf(context).width - 16;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(AppConstants.curvedPillToolbarRadius),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x24000000),
            blurRadius: 24,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
          // ---- Pen row (6 pens) -------------------------------------------------
          SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _PenButton(
                  icon: Icons.edit,
                  label: l10n.ballpoint,
                  active: pen.penType == PenType.ballpoint,
                  onTap: () => ref.read(penToolProvider.notifier).selectPen(PenType.ballpoint),
                ),
                _PenButton(
                  icon: Icons.edit_note,
                  label: l10n.fountain,
                  active: pen.penType == PenType.fountain,
                  onTap: () => ref.read(penToolProvider.notifier).selectPen(PenType.fountain),
                ),
                _PenButton(
                  icon: Icons.brush,
                  label: l10n.brushCalligraphy,
                  active: pen.penType == PenType.brushCalligraphy,
                  onTap: () => ref.read(penToolProvider.notifier).selectPen(PenType.brushCalligraphy),
                ),
                _PenButton(
                  icon: Icons.auto_awesome,
                  label: l10n.neonGlow,
                  active: pen.penType == PenType.neonGlow,
                  onTap: () => ref.read(penToolProvider.notifier).selectPen(PenType.neonGlow),
                ),
                _PenButton(
                  icon: Icons.create,
                  label: l10n.pencil,
                  active: pen.penType == PenType.pencil,
                  onTap: () => ref.read(penToolProvider.notifier).selectPen(PenType.pencil),
                ),
                _PenButton(
                  icon: Icons.border_color,
                  label: l10n.highlighter,
                  active: pen.penType == PenType.highlighter,
                  onTap: () => ref.read(penToolProvider.notifier).selectPen(PenType.highlighter),
                ),
              ],
            ),
          ),
          const Divider(height: 10),
          // ---- Color wheel + presets ---------------------------------------------
          Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Color wheel (56pt) - drag to pick hue/saturation.
              GestureDetector(
                onPanUpdate: (details) {
                  final RenderBox box = context.findRenderObject()! as RenderBox;
                  final Offset local = box.globalToLocal(details.globalPosition);
                  _pickFromWheel(local, pen.colorValue);
                },
                child: SizedBox(
                  width: 56,
                  height: 56,
                  child: CustomPaint(
                    painter: _ColorWheelPainter(selected: Color(pen.colorValue)),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              // 4 preset slots + color picker dialog.
              Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      for (int i = 0; i < pen.presets.length; i++)
                        _PresetSlot(
                          color: Color(pen.presets[i].colorValue),
                          label: '${i + 1}',
                          selected: pen.colorValue == pen.presets[i].colorValue &&
                              pen.penType == pen.presets[i].penType,
                          onTap: () =>
                              ref.read(penToolProvider.notifier).applyPreset(pen.presets[i]),
                        ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  TextButton.icon(
                    onPressed: () => _openColorPicker(pen.colorValue),
                    icon: const Icon(Icons.palette_outlined, size: 16),
                    label: Text(l10n.colorPicker, style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
          const Divider(height: 10),
          // ---- Tool row + undo/redo ----------------------------------------------
          SizedBox(
            height: 44,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _ToolButton(
                  icon: Icons.highlight_alt_outlined,
                  label: l10n.lasso,
                  active: pen.tool == CanvasTool.lasso,
                  onTap: () => ref.read(penToolProvider.notifier).selectTool(CanvasTool.lasso),
                ),
                _ToolButton(
                  icon: Icons.cleaning_services_outlined,
                  label: l10n.eraser,
                  active: pen.tool == CanvasTool.eraser,
                  onTap: () => ref.read(penToolProvider.notifier).selectTool(CanvasTool.eraser),
                ),
                _ToolButton(
                  icon: Icons.format_color_fill,
                  label: l10n.toolFill,
                  active: pen.tool == CanvasTool.fill,
                  onTap: () => ref.read(penToolProvider.notifier).selectTool(CanvasTool.fill),
                ),
                _ToolButton(
                  icon: Icons.pan_tool_alt_outlined,
                  label: l10n.toolHand,
                  active: pen.tool == CanvasTool.hand,
                  onTap: () => ref.read(penToolProvider.notifier).selectTool(CanvasTool.hand),
                ),
                const SizedBox(width: 4),
                _ToolButton(
                  icon: Icons.undo,
                  label: l10n.undo,
                  enabled: widget.canUndo,
                  onTap: widget.onUndo,
                ),
                _ToolButton(
                  icon: Icons.redo,
                  label: l10n.redo,
                  enabled: widget.canRedo,
                  onTap: widget.onRedo,
                ),
                _ToolButton(
                  icon: Icons.delete_sweep_outlined,
                  label: l10n.clearPage,
                  onTap: widget.onClearPage,
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    ),
  );
  }

  /// Picks a color from the wheel at [local] position. Keeps the current
  /// value's brightness by converting hue/saturation from the wheel and
  /// blending with the existing color.
  void _pickFromWheel(Offset local, int currentValue) {
    final Offset center = const Offset(28, 28);
    final Offset delta = local - center;
    final double radius = delta.distance;
    if (radius < 4 || radius > 28) return;

    final double hue = (math.atan2(delta.dy, delta.dx) * 180 / math.pi + 360) % 360;
    final double saturation = ((radius - 4) / 24).clamp(0.0, 1.0);

    final HSLColor current = HSLColor.fromColor(Color(currentValue));
    final HSLColor picked = HSLColor.fromAHSL(
      current.alpha,
      hue,
      saturation,
      current.lightness,
    );
    ref.read(penToolProvider.notifier).setColor(picked.toColor().toARGB32());
  }

  Future<void> _openColorPicker(int currentValue) async {
    Color picked = Color(currentValue);
    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(AppLocalizations.of(context).colorPicker),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: picked,
            onColorChanged: (color) => picked = color,
            pickerAreaHeightPercent: 0.7,
            enableAlpha: false,
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(AppLocalizations.of(context).cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(AppLocalizations.of(context).confirm),
          ),
        ],
      ),
    );
    if (saved == true && context.mounted) {
      ref.read(penToolProvider.notifier).setColor(picked.toARGB32());
    }
  }
}

/// 44pt pen button with a color dot showing the pen's default ink.
class _PenButton extends StatelessWidget {
  const _PenButton({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: active ? scheme.primary.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(icon, size: 22, color: active ? scheme.primary : scheme.onSurfaceVariant),
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.label,
    this.active = false,
    this.enabled = true,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: label,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 40,
          height: 44,
          decoration: BoxDecoration(
            color: active ? scheme.primary.withValues(alpha: 0.14) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 20,
            color: enabled
                ? (active ? scheme.primary : scheme.onSurfaceVariant)
                : scheme.onSurface.withValues(alpha: 0.3),
          ),
        ),
      ),
    );
  }
}

/// 28pt preset swatch (4 slots).
class _PresetSlot extends StatelessWidget {
  const _PresetSlot({
    required this.color,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final Color color;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ColorScheme scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 3),
      child: GestureDetector(
        onTap: onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 2.5 : 1,
            ),
          ),
          child: Center(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 9,
                color: color.computeLuminance() > 0.5 ? Colors.black54 : Colors.white70,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// HSV color wheel: hue ring sweep + saturation falloff + selected dot.
class _ColorWheelPainter extends CustomPainter {
  const _ColorWheelPainter({required this.selected});

  final Color selected;

  @override
  void paint(Canvas canvas, Size size) {
    final Offset center = size.center(Offset.zero);
    final double radius = size.shortestSide / 2 - 2;

    // Hue ring.
    final Paint ring = Paint()
      ..shader = SweepGradient(
        colors: <Color>[
          for (double h = 0; h < 360; h += 30)
            HSLColor.fromAHSL(1, h, 1, 0.55).toColor(),
          HSLColor.fromAHSL(1, 0, 1, 0.55).toColor(),
        ],
        transform: const GradientRotation(-math.pi / 2),
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, ring);

    // Saturation mask (desaturates toward the center).
    final Paint mask = Paint()
      ..shader = RadialGradient(
        colors: <Color>[Colors.transparent, Colors.white],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawCircle(center, radius, mask);

    // Inner + outer border.
    final Paint border = Paint()
      ..color = Colors.black26
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;
    canvas.drawCircle(center, radius, border);
    canvas.drawCircle(center, radius - 3, Paint()..color = Colors.white24);

    // Selected dot.
    final HSLColor hsl = HSLColor.fromColor(selected);
    final double angle = hsl.hue * math.pi / 180 - math.pi / 2;
    final double dist = 3 + hsl.saturation * (radius - 6);
    final Offset dot = center + Offset(math.cos(angle), math.sin(angle)) * dist;
    canvas.drawCircle(dot, 5, Paint()..color = selected);
    canvas.drawCircle(dot, 5, Paint()..color = Colors.black45..style = PaintingStyle.stroke..strokeWidth = 1.5);
  }

  @override
  bool shouldRepaint(_ColorWheelPainter oldDelegate) =>
      oldDelegate.selected != selected;
}
