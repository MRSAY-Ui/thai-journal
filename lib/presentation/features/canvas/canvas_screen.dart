import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/services/haptic_service.dart';
import '../../../core/utils/lasso_math.dart';
import '../../../data/models/paper_template_model.dart';
import 'widgets/canvas_pickers.dart';
import '../../../data/models/sticker_instance_model.dart';
import '../../../data/models/stroke_model.dart';
import '../../providers/audio_sync_provider.dart';
import '../../providers/canvas_provider.dart';
import '../../providers/pen_tool_provider.dart';
import '../../providers/paper_provider.dart';
import 'widgets/canvas_toolbar.dart';
import 'widgets/paper_painter.dart';
import 'widgets/sticker_layer.dart';
import 'widgets/stroke_painter.dart';

/// The single-page canvas editor (PLAN.md Phase 4 - infinite canvas with
/// pan/zoom; Phase 5 - lasso + shape snap; Phase 6 - fill, stickers, audio
/// sync).
///
/// Gestures are handled by ONE scale recognizer: two fingers always pan/zoom;
/// one finger runs the active tool (pen / lasso / eraser / fill / hand).
/// Screen <-> world conversion is `world = (screen - offset) / zoom`.
class CanvasScreen extends ConsumerStatefulWidget {
  const CanvasScreen({
    super.key,
    required this.notebookId,
    required this.pageId,
  });

  final String notebookId;
  final String pageId;

  @override
  ConsumerState<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends ConsumerState<CanvasScreen> {
  static const double _minZoom = 0.25;
  static const double _maxZoom = 4.0;

  /// Page size in world units (A4 ratio).
  static const Size _pageSize = Size(794, 1123);

  /// Eraser touch radius in world units.
  static const double _eraserRadius = 16;

  double _zoom = 1.0;
  Offset _offset = Offset.zero;
  bool _pinching = false;
  double _pinchStartZoom = 1.0;
  Offset _pinchStartFocal = Offset.zero;

  /// Last single-finger focal point in screen space (for stroke end / fill).
  Offset _lastFocal = Offset.zero;

  /// Lasso path in world coordinates (active while drawing).
  List<Offset> _lassoPath = const <Offset>[];

  /// Erase path in world coordinates (batched, committed on pointer up).
  List<Offset> _erasePath = const <Offset>[];

  /// True when a one-finger drag started inside the selection bounds (move).
  bool _movingSelection = false;

  @override
  void initState() {
    super.initState();
    // Center the page on screen at 1:1 once we know the viewport size.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final Size screen = MediaQuery.sizeOf(context);
      _offset = Offset(
        (screen.width - _pageSize.width) / 2,
        (screen.height - _pageSize.height) / 2,
      );
      setState(() {});
    });
  }

  Offset _toWorld(Offset screen) => (screen - _offset) / _zoom;

  @override
  Widget build(BuildContext context) {
    final canvas = ref.watch(canvasProvider(widget.pageId));
    final audio = ref.watch(audioSyncProvider);
    final template = ref.watch(paperProvider(canvas.paperTemplateId));
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;

    if (!canvas.loaded) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    // Audio-sync illumination: strokes not yet reached by playback are dimmed.
    final Set<String> dimmed = <String>{};
    if (audio.isPlaying && audio.entry?.pageId == widget.pageId) {
      final int pos = audio.position.inMilliseconds;
      for (final stroke in canvas.strokes) {
        if (stroke.timestampMs > pos) dimmed.add(stroke.id);
      }
    }

    return Scaffold(
      backgroundColor: scheme.surfaceContainerLowest,
      body: Stack(
        children: <Widget>[
          // ---- The infinite canvas -------------------------------------------
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onScaleStart: _onScaleStart,
              onScaleUpdate: _onScaleUpdate,
              onScaleEnd: _onScaleEnd,
              child: ClipRect(
                child: Transform(
                  transform: Matrix4.identity()
                    ..translateByDouble(_offset.dx, _offset.dy, 0, 1)
                    ..scaleByDouble(_zoom, _zoom, 1, 1),
                  child: SizedBox(
                    width: _pageSize.width,
                    height: _pageSize.height,
                    child: Stack(
                      children: <Widget>[
                        // Paper + strokes (one paint pass).
                        Positioned.fill(
                          child: CustomPaint(
                            painter: _CanvasPainter(
                              template: template,
                              strokes: canvas.strokes,
                              pendingStroke: canvas.pendingStroke,
                              selectedStrokeIds: canvas.selectedStrokeIds,
                              dimmedStrokeIds: dimmed,
                            ),
                          ),
                        ),
                        // Stickers (interactive widgets above the ink).
                        Positioned.fill(
                          child: StickerLayer(
                            stickers: canvas.stickers,
                            pageSize: _pageSize,
                            selectedId: null,
                            onSelect: (_) {},
                            onMove: _moveSticker,
                            onTransform: _transformSticker,
                            onDelete: (id) => ref
                                .read(canvasProvider(widget.pageId).notifier)
                                .removeSticker(id),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          // ---- Lasso preview overlay (world space) ----------------------------
          if (_lassoPath.length > 1)
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _LassoPainter(_lassoPath, _zoom, _offset),
                ),
              ),
            ),
          // ---- Top-right canvas actions (paper + stickers) ---------------------
          Positioned(
            top: MediaQuery.paddingOf(context).top + 8,
            right: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                _CanvasActionButton(
                  tooltip: l10n.paperTemplate,
                  icon: Icons.grid_on_outlined,
                  onTap: () async {
                    final String? id = await showPaperTemplatePicker(context, ref);
                    if (id != null && mounted) {
                      await ref
                          .read(canvasProvider(widget.pageId).notifier)
                          .setPaperTemplate(id);
                    }
                  },
                ),
                const SizedBox(height: 8),
                _CanvasActionButton(
                  tooltip: l10n.addSticker,
                  icon: Icons.emoji_emotions_outlined,
                  onTap: () async {
                    final sticker = await showStickerPicker(
                      context,
                      pageId: widget.pageId,
                    );
                    if (sticker != null && mounted) {
                      await ref
                          .read(canvasProvider(widget.pageId).notifier)
                          .addSticker(sticker.copyWith(
                            x: 320,
                            y: 480,
                          ));
                    }
                  },
                ),
              ],
            ),
          ),
          // ---- Selection action bar -------------------------------------------
          if (canvas.selectedStrokeIds.isNotEmpty)
            Positioned(
              top: MediaQuery.paddingOf(context).top + 8,
              left: 0,
              right: 0,
              child: Center(child: _SelectionBar(canvas: canvas)),
            ),
          // ---- Bottom toolbar ------------------------------------------------
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  _AudioSyncControls(audio: audio),
                  CanvasToolbar(
                    canUndo: canvas.canUndo,
                    canRedo: canvas.canRedo,
                    onUndo: () =>
                        ref.read(canvasProvider(widget.pageId).notifier).undo(),
                    onRedo: () =>
                        ref.read(canvasProvider(widget.pageId).notifier).redo(),
                    onClearPage: _confirmClearPage,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Gesture handling
  // ---------------------------------------------------------------------------
  void _onScaleStart(ScaleStartDetails details) {
    _pinchStartZoom = _zoom;
    _pinchStartFocal = details.localFocalPoint;
    _lastFocal = details.localFocalPoint;
    _pinching = details.pointerCount >= 2;
    if (_pinching) return;

    final PenToolState pen = ref.read(penToolProvider);
    final canvas = ref.read(canvasProvider(widget.pageId));
    final Offset world = _toWorld(details.localFocalPoint);

    switch (pen.tool) {
      case CanvasTool.pen:
        ref.read(canvasProvider(widget.pageId).notifier).startStroke(
              point: world,
              penType: pen.penType,
              colorValue: pen.colorValue,
              thickness: pen.thickness,
              timestampMs: ref.read(audioSyncProvider).strokeTimestampMs,
            );
        break;
      case CanvasTool.lasso:
        // Drag inside an existing selection moves it; otherwise new lasso.
        final Rect selBounds = _selectionBounds(canvas);
        if (canvas.selectedStrokeIds.isNotEmpty &&
            selBounds.inflate(12).contains(world)) {
          _movingSelection = true;
        } else {
          _lassoPath = <Offset>[world];
        }
        break;
      case CanvasTool.eraser:
        _erasePath = <Offset>[world];
        break;
      case CanvasTool.fill:
      case CanvasTool.hand:
        break;
    }
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    _lastFocal = details.localFocalPoint;

    if (details.pointerCount >= 2 || _pinching) {
      _pinching = true;
      final double newZoom =
          (_pinchStartZoom * details.scale).clamp(_minZoom, _maxZoom);
      final Offset focalWorld = _toWorld(_pinchStartFocal);
      _zoom = newZoom;
      // Keep the world point under the focal stable while zooming + panning.
      _offset = details.localFocalPoint - focalWorld * newZoom;
      setState(() {});
      return;
    }

    final PenToolState pen = ref.read(penToolProvider);
    final CanvasNotifier notifier =
        ref.read(canvasProvider(widget.pageId).notifier);
    final Offset world = _toWorld(details.localFocalPoint);

    switch (pen.tool) {
      case CanvasTool.pen:
        notifier.extendStroke(world);
        break;
      case CanvasTool.lasso:
        if (_movingSelection) {
          notifier.moveSelection(details.focalPointDelta / _zoom);
        } else {
          _lassoPath = <Offset>[..._lassoPath, world];
          setState(() {});
        }
        break;
      case CanvasTool.eraser:
        _erasePath = <Offset>[..._erasePath, world];
        break;
      case CanvasTool.hand:
        _offset += details.focalPointDelta;
        setState(() {});
        break;
      case CanvasTool.fill:
        break;
    }
  }

  void _onScaleEnd(ScaleEndDetails details) {
    if (_pinching) {
      _pinching = false;
      return;
    }

    final PenToolState pen = ref.read(penToolProvider);
    final CanvasNotifier notifier =
        ref.read(canvasProvider(widget.pageId).notifier);

    switch (pen.tool) {
      case CanvasTool.pen:
        notifier.endStroke(
          point: _toWorld(_lastFocal),
          endTimestampMs: DateTime.now().millisecondsSinceEpoch,
        );
        HapticService.medium();
        break;
      case CanvasTool.lasso:
        if (_movingSelection) {
          _movingSelection = false;
          notifier.commitSelectionMove();
        } else if (_lassoPath.length >= 3) {
          _completeLasso(_lassoPath);
        }
        _lassoPath = const <Offset>[];
        setState(() {});
        break;
      case CanvasTool.eraser:
        if (_erasePath.isNotEmpty) {
          notifier.eraseAlong(_erasePath, _eraserRadius);
        }
        _erasePath = const <Offset>[];
        break;
      case CanvasTool.fill:
        notifier.fillAt(_toWorld(_lastFocal), ref.read(penToolProvider).colorValue);
        HapticService.light();
        break;
      case CanvasTool.hand:
        break;
    }
  }

  void _completeLasso(List<Offset> polygon) {
    final CanvasState canvas = ref.read(canvasProvider(widget.pageId));
    final Set<String> selected = <String>{};
    for (final stroke in canvas.strokes) {
      for (final p in stroke.points) {
        final Offset point = Offset(p.x, p.y);
        if (LassoMath.containsPoint(polygon, point) ||
            LassoMath.nearPolyline(polygon, point, 12)) {
          selected.add(stroke.id);
          break;
        }
      }
    }
    ref.read(canvasProvider(widget.pageId).notifier).selectStrokes(selected);
    HapticService.light();
  }

  Rect _selectionBounds(CanvasState canvas) {
    double minX = double.infinity, minY = double.infinity;
    double maxX = double.negativeInfinity, maxY = double.negativeInfinity;
    for (final stroke in canvas.strokes) {
      if (!canvas.selectedStrokeIds.contains(stroke.id)) continue;
      for (final p in stroke.points) {
        minX = math.min(minX, p.x);
        minY = math.min(minY, p.y);
        maxX = math.max(maxX, p.x);
        maxY = math.max(maxY, p.y);
      }
    }
    if (minX == double.infinity) return Rect.zero;
    return Rect.fromLTRB(minX, minY, maxX, maxY);
  }

  void _moveSticker(String id, Offset worldDelta) {
    final CanvasState canvas = ref.read(canvasProvider(widget.pageId));
    final StickerInstanceModel? sticker = _findSticker(canvas, id);
    if (sticker == null) return;
    ref.read(canvasProvider(widget.pageId).notifier).updateSticker(
          id,
          x: sticker.x + worldDelta.dx,
          y: sticker.y + worldDelta.dy,
        );
  }

  void _transformSticker(String id, double scale, double rotation) {
    final CanvasState canvas = ref.read(canvasProvider(widget.pageId));
    final StickerInstanceModel? sticker = _findSticker(canvas, id);
    if (sticker == null) return;
    ref.read(canvasProvider(widget.pageId).notifier).updateSticker(
          id,
          scale: scale,
          rotation: rotation,
        );
  }

  StickerInstanceModel? _findSticker(CanvasState canvas, String id) {
    for (final sticker in canvas.stickers) {
      if (sticker.id == id) return sticker;
    }
    return null;
  }

  Future<void> _confirmClearPage() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.clearPage),
        content: Text(l10n.clearPageConfirm),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(l10n.confirm),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(canvasProvider(widget.pageId).notifier).clearPage();
    }
  }
}

/// 44pt round action button on the canvas chrome.
class _CanvasActionButton extends StatelessWidget {
  const _CanvasActionButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: 3,
      color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
      shape: const CircleBorder(),
      child: IconButton(
        tooltip: tooltip,
        onPressed: onTap,
        icon: Icon(icon),
      ),
    );
  }
}

/// Single paint pass: paper template + strokes + selection + pending stroke.
class _CanvasPainter extends CustomPainter {
  _CanvasPainter({
    required this.template,
    required this.strokes,
    required this.pendingStroke,
    required this.selectedStrokeIds,
    required this.dimmedStrokeIds,
  });

  final PaperTemplateModel template;
  final List<StrokeModel> strokes;
  final StrokeModel? pendingStroke;
  final Set<String> selectedStrokeIds;
  final Set<String> dimmedStrokeIds;

  @override
  void paint(Canvas canvas, Size size) {
    PaperPainter(template: template).paint(canvas, size);
    StrokePainter(
      strokes: strokes,
      pendingStroke: pendingStroke,
      selectedStrokeIds: selectedStrokeIds,
      dimmedStrokeIds: dimmedStrokeIds,
    ).paint(canvas, size);
  }

  @override
  bool shouldRepaint(_CanvasPainter oldDelegate) =>
      oldDelegate.template.type != template.type ||
      oldDelegate.strokes != strokes ||
      oldDelegate.pendingStroke != pendingStroke ||
      oldDelegate.selectedStrokeIds != selectedStrokeIds ||
      oldDelegate.dimmedStrokeIds != dimmedStrokeIds;
}

/// Translucent lasso preview path (world coords -> screen).
class _LassoPainter extends CustomPainter {
  _LassoPainter(this.path, this.zoom, this.offset);

  final List<Offset> path;
  final double zoom;
  final Offset offset;

  @override
  void paint(Canvas canvas, Size size) {
    if (path.length < 2) return;
    final Paint fill = Paint()..color = const Color(0x223D5A80);
    final Paint stroke = Paint()
      ..color = const Color(0xFF3D5A80)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;
    final Path p = Path()..moveTo(path.first.dx, path.first.dy);
    for (final point in path.skip(1)) {
      p.lineTo(point.dx, point.dy);
    }
    if (path.length > 2) p.close();
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.scale(zoom, zoom);
    canvas.drawPath(p, fill);
    canvas.drawPath(p, stroke);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_LassoPainter oldDelegate) =>
      oldDelegate.path != path || oldDelegate.zoom != zoom || oldDelegate.offset != offset;
}

/// Floating action bar shown while strokes are selected.
class _SelectionBar extends ConsumerWidget {
  const _SelectionBar({required this.canvas});

  final CanvasState canvas;

  static const Uuid _uuid = Uuid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(canvasProvider(canvas.pageId).notifier);

    Future<void> recolor() async {
      int color = 0xFF1D1D1F;
      await showDialog<void>(
        context: context,
        builder: (context) => SimpleDialog(
          title: Text(l10n.recolorSelection),
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  for (final c in const <int>[
                    0xFF1D1D1F, 0xFF3D5A80, 0xFFE07A5F, 0xFFF2CC8F,
                    0xFF2A9D8F, 0xFFE63946, 0xFF8338EC, 0xFFFFBE0B,
                  ])
                    GestureDetector(
                      onTap: () {
                        color = c;
                        Navigator.pop(context);
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.black12),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      );
      await notifier.recolorSelection(color);
    }

    Future<void> duplicate() async {
      final List<StrokeModel> copies = <StrokeModel>[];
      for (final stroke in canvas.strokes) {
        if (!canvas.selectedStrokeIds.contains(stroke.id)) continue;
        copies.add(stroke.copyWith(
          id: _uuid.v4(),
          points: stroke.points
              .map((p) => StrokePoint(
                    x: p.x + 24,
                    y: p.y + 24,
                    pressure: p.pressure,
                  ))
              .toList(),
        ));
      }
      await notifier.duplicateStrokes(copies);
    }

    return Material(
      elevation: 6,
      borderRadius: BorderRadius.circular(999),
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Text(
              l10n.selectionCount(canvas.selectedStrokeIds.length),
              style: Theme.of(context).textTheme.labelMedium,
            ),
            IconButton(
              tooltip: l10n.deleteSelection,
              icon: const Icon(Icons.delete_outline),
              onPressed: () => notifier.deleteSelection(),
            ),
            IconButton(
              tooltip: l10n.recolorSelection,
              icon: const Icon(Icons.palette_outlined),
              onPressed: recolor,
            ),
            IconButton(
              tooltip: l10n.duplicateSelection,
              icon: const Icon(Icons.copy_outlined),
              onPressed: duplicate,
            ),
            IconButton(
              tooltip: l10n.close,
              icon: const Icon(Icons.close),
              onPressed: notifier.clearSelection,
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating audio sync controls: record / playback + seek (Phase 6).
class _AudioSyncControls extends ConsumerWidget {
  const _AudioSyncControls({required this.audio});

  final AudioSyncState audio;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final notifier = ref.read(audioSyncProvider.notifier);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        elevation: 4,
        borderRadius: BorderRadius.circular(999),
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.92),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (audio.isRecording)
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.circle, color: Colors.red, size: 10),
                      SizedBox(width: 4),
                      Text('REC', style: TextStyle(fontSize: 12)),
                    ],
                  ),
                ),
              IconButton(
                tooltip: audio.isRecording ? l10n.stopRecording : l10n.recordAudio,
                icon: Icon(audio.isRecording ? Icons.stop : Icons.mic),
                onPressed: audio.isRecording
                    ? () => notifier.stopRecording()
                    : () async {
                        final ok = await notifier.startRecording();
                        if (!ok && context.mounted) {
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(content: Text(l10n.audioUnsupported)),
                            );
                        }
                      },
              ),
              if (audio.entry != null) ...<Widget>[
                IconButton(
                  tooltip: audio.isPlaying ? l10n.pauseAudio : l10n.playAudio,
                  icon: Icon(audio.isPlaying ? Icons.pause : Icons.play_arrow),
                  onPressed: audio.isPlaying
                      ? () => notifier.pause()
                      : () => notifier.play(),
                ),
                SizedBox(
                  width: 90,
                  child: Slider(
                    min: 0,
                    max: math.max(1, audio.entry!.durationMs.toDouble()),
                    value: audio.position.inMilliseconds
                        .clamp(0, audio.entry!.durationMs)
                        .toDouble(),
                    onChanged: (value) => notifier.seek(value.round()),
                  ),
                ),
                Text(
                  _fmt(Duration(milliseconds: audio.position.inMilliseconds)),
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  static String _fmt(Duration d) {
    final String m = d.inMinutes.toString().padLeft(2, '0');
    final String s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }
}
