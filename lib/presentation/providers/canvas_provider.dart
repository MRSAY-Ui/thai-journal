import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/services/hive_service.dart';
import '../../core/utils/ink_engine.dart';
import '../../core/utils/lasso_math.dart';
import '../../core/utils/shape_detector.dart';
import '../../data/models/page_model.dart';
import '../../data/models/sticker_instance_model.dart';
import '../../data/models/stroke_model.dart';

/// Repository used by the canvas (page + stroke + sticker persistence).
final canvasRepositoryProvider = Provider<CanvasPersistence>((ref) => CanvasPersistence());

/// Thin persistence facade for the canvas - keeps HiveService behind one seam
/// so tests can inject an in-memory fake.
class CanvasPersistence {
  PageModel? loadPage(String pageId) => HiveService.pageBox.get(pageId);

  StrokeModel? loadStroke(String strokeId) => HiveService.strokeBox.get(strokeId);

  Future<void> savePage(PageModel page) => HiveService.pageBox.put(page.id, page);

  Future<void> saveStroke(StrokeModel stroke) => HiveService.strokeBox.put(stroke.id, stroke);
}

/// One undo/redo step: a full snapshot of the page content.
class CanvasSnapshot {
  final List<StrokeModel> strokes;
  final List<StickerInstanceModel> stickers;

  const CanvasSnapshot({required this.strokes, required this.stickers});
}

/// Per-page canvas state (PLAN.md Section 2 - canvasProvider). Created per
/// page id via `canvasProvider(pageId)`; kept alive so undo stacks survive
/// page switches in book mode.
class CanvasState {
  final String pageId;

  /// The persisted page (null until loaded).
  final PageModel? page;

  final List<StrokeModel> strokes;
  final List<StickerInstanceModel> stickers;

  /// In-progress stroke (not yet committed).
  final StrokeModel? pendingStroke;

  /// Stroke ids caught by the lasso.
  final Set<String> selectedStrokeIds;

  final List<CanvasSnapshot> undoStack;
  final List<CanvasSnapshot> redoStack;
  final bool loaded;

  const CanvasState({
    required this.pageId,
    this.page,
    this.strokes = const <StrokeModel>[],
    this.stickers = const <StickerInstanceModel>[],
    this.pendingStroke,
    this.selectedStrokeIds = const <String>{},
    this.undoStack = const <CanvasSnapshot>[],
    this.redoStack = const <CanvasSnapshot>[],
    this.loaded = false,
  });

  bool get canUndo => undoStack.isNotEmpty;
  bool get canRedo => redoStack.isNotEmpty;

  /// Paper template id of the current page (paperProvider renders it).
  String get paperTemplateId => page?.paperTemplateId ?? 'paper_blank';

  CanvasState copyWith({
    PageModel? Function()? page,
    List<StrokeModel>? strokes,
    List<StickerInstanceModel>? stickers,
    StrokeModel? Function()? pendingStroke,
    Set<String>? selectedStrokeIds,
    List<CanvasSnapshot>? undoStack,
    List<CanvasSnapshot>? redoStack,
    bool? loaded,
  }) =>
      CanvasState(
        pageId: pageId,
        page: page != null ? page() : this.page,
        strokes: strokes ?? this.strokes,
        stickers: stickers ?? this.stickers,
        pendingStroke: pendingStroke != null ? pendingStroke() : this.pendingStroke,
        selectedStrokeIds: selectedStrokeIds ?? this.selectedStrokeIds,
        undoStack: undoStack ?? this.undoStack,
        redoStack: redoStack ?? this.redoStack,
        loaded: loaded ?? this.loaded,
      );
}

/// Handles the stroke stack, undo/redo, lasso selection, shape snap, stickers,
/// fill and paper templates for ONE page. High-frequency updates stay isolated
/// to this notifier (PLAN.md Section 2: "keep isolated").
class CanvasNotifier extends StateNotifier<CanvasState> {
  CanvasNotifier(this.pageId, this._persistence)
      : super(CanvasState(pageId: pageId)) {
    _load();
  }

  final String pageId;
  final CanvasPersistence _persistence;
  static const int _maxUndoDepth = 30;

  Future<void> _load() async {
    final PageModel? page = _persistence.loadPage(pageId);
    if (page == null) {
      state = state.copyWith(loaded: true);
      return;
    }
    final List<StrokeModel> strokes = <StrokeModel>[];
    for (final strokeId in page.strokeIds) {
      final StrokeModel? stroke = _persistence.loadStroke(strokeId);
      if (stroke != null) strokes.add(stroke);
    }
    state = state.copyWith(
      page: () => page,
      strokes: strokes,
      stickers: page.stickerInstances,
      loaded: true,
    );
  }

  // ---------------------------------------------------------------------------
  // Drawing
  // ---------------------------------------------------------------------------
  void startStroke({
    required Offset point,
    required PenType penType,
    required int colorValue,
    required double thickness,
    required int timestampMs,
  }) {
    state = state.copyWith(
      pendingStroke: () => StrokeModel(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        points: <StrokePoint>[StrokePoint(x: point.dx, y: point.dy)],
        penType: penType.wire,
        colorValue: colorValue,
        thickness: thickness,
        timestampMs: timestampMs,
      ),
    );
  }

  void extendStroke(Offset point) {
    final StrokeModel? pending = state.pendingStroke;
    if (pending == null) return;
    if (!InkEngine.shouldKeepPoint(point, pending.points)) return;
    state = state.copyWith(
      pendingStroke: () => pending.copyWith(
        points: <StrokePoint>[
          ...pending.points,
          StrokePoint(x: point.dx, y: point.dy),
        ],
      ),
    );
  }

  /// Commits the pending stroke. When the pen was held still for >= 500ms the
  /// Shape Precision Engine snaps it to a perfect shape (Phase 5).
  Future<void> endStroke({
    required Offset point,
    required int endTimestampMs,
  }) async {
    final StrokeModel? pending = state.pendingStroke;
    if (pending == null) return;
    final List<StrokePoint> raw = <StrokePoint>[
      ...pending.points,
      StrokePoint(x: point.dx, y: point.dy),
    ];

    final bool heldForSnap =
        endTimestampMs - pending.timestampMs >= ShapeDetector.holdDuration.inMilliseconds;

    String? shapeType;
    bool isClosed = false;
    List<StrokePoint> finalPoints = InkEngine.simulatePressure(raw);

    if (heldForSnap && raw.length >= 3) {
      final ShapeResult? shape = ShapeDetector.snap(
        raw.map((p) => Offset(p.x, p.y)).toList(),
      );
      if (shape != null) {
        shapeType = shape.type.wire;
        isClosed = shape.type != ShapeType.line;
        finalPoints = shape.points
            .map((o) => StrokePoint(x: o.dx, y: o.dy, pressure: 1.0))
            .toList();
      }
    }

    final StrokeModel stroke = pending.copyWith(
      points: finalPoints,
      isClosed: isClosed,
      shapeType: () => shapeType,
    );

    _pushUndo(state.strokes, state.stickers);
    state = state.copyWith(
      strokes: <StrokeModel>[...state.strokes, stroke],
      pendingStroke: () => null,
    );
    await _persistence.saveStroke(stroke);
    await _persistContent();
  }

  void cancelStroke() {
    state = state.copyWith(pendingStroke: () => null);
  }

  // ---------------------------------------------------------------------------
  // Undo / redo
  // ---------------------------------------------------------------------------
  Future<void> undo() async {
    if (state.undoStack.isEmpty) return;
    final CanvasSnapshot previous = state.undoStack.last;
    final CanvasSnapshot current =
        CanvasSnapshot(strokes: state.strokes, stickers: state.stickers);
    state = state.copyWith(
      strokes: previous.strokes,
      stickers: previous.stickers,
      undoStack: state.undoStack.sublist(0, state.undoStack.length - 1),
      redoStack: <CanvasSnapshot>[...state.redoStack, current],
      selectedStrokeIds: const <String>{},
    );
    await _persistContent();
  }

  Future<void> redo() async {
    if (state.redoStack.isEmpty) return;
    final CanvasSnapshot next = state.redoStack.last;
    final CanvasSnapshot current =
        CanvasSnapshot(strokes: state.strokes, stickers: state.stickers);
    state = state.copyWith(
      strokes: next.strokes,
      stickers: next.stickers,
      redoStack: state.redoStack.sublist(0, state.redoStack.length - 1),
      undoStack: <CanvasSnapshot>[...state.undoStack, current],
      selectedStrokeIds: const <String>{},
    );
    await _persistContent();
  }

  /// Pushes a snapshot onto the undo stack (called before destructive ops).
  void _pushUndo(List<StrokeModel> strokes, List<StickerInstanceModel> stickers) {
    final List<CanvasSnapshot> stack = <CanvasSnapshot>[
      ...state.undoStack,
      CanvasSnapshot(strokes: strokes, stickers: stickers),
    ];
    final List<CanvasSnapshot> trimmed =
        stack.length > _maxUndoDepth ? stack.sublist(stack.length - _maxUndoDepth) : stack;
    state = state.copyWith(undoStack: trimmed, redoStack: const <CanvasSnapshot>[]);
  }

  Future<void> _persistContent() async {
    final PageModel? page = state.page;
    if (page == null) return;
    await _persistence.savePage(page.copyWith(
      strokeIds: state.strokes.map((s) => s.id).toList(),
      stickerInstances: state.stickers,
    ));
  }

  // ---------------------------------------------------------------------------
  // Lasso selection (Phase 5)
  // ---------------------------------------------------------------------------
  void selectStrokes(Set<String> strokeIds) {
    state = state.copyWith(selectedStrokeIds: strokeIds);
  }

  void clearSelection() {
    state = state.copyWith(selectedStrokeIds: const <String>{});
  }

  /// Live move during a drag: updates state only (no per-frame Hive writes).
  /// Call [commitSelectionMove] when the drag ends to persist.
  void moveSelection(Offset delta) {
    final Set<String> ids = state.selectedStrokeIds;
    if (ids.isEmpty) return;
    final List<StrokeModel> updated = state.strokes.map((s) {
      if (!ids.contains(s.id)) return s;
      return s.copyWith(
        points: s.points
            .map((p) => StrokePoint(x: p.x + delta.dx, y: p.y + delta.dy, pressure: p.pressure))
            .toList(),
      );
    }).toList();
    state = state.copyWith(strokes: updated);
  }

  /// Persists strokes changed by the last [moveSelection] drag.
  Future<void> commitSelectionMove() async {
    final Set<String> ids = state.selectedStrokeIds;
    for (final stroke in state.strokes) {
      if (ids.contains(stroke.id)) await _persistence.saveStroke(stroke);
    }
  }

  /// Eraser (Phase 3/5): removes every stroke whose any point passes within
  /// [radius] world-units of the erase path.
  Future<void> eraseAlong(List<Offset> path, double radius) async {
    if (path.isEmpty) return;
    final Set<String> toRemove = <String>{};
    for (final stroke in state.strokes) {
      final List<Offset> pts = stroke.points.map((p) => Offset(p.x, p.y)).toList();
      for (final point in pts) {
        if (LassoMath.nearPolyline(path, point, radius)) {
          toRemove.add(stroke.id);
          break;
        }
      }
    }
    if (toRemove.isEmpty) return;
    _pushUndo(state.strokes, state.stickers);
    state = state.copyWith(
      strokes: state.strokes.where((s) => !toRemove.contains(s.id)).toList(),
      selectedStrokeIds: const <String>{},
    );
    await _persistContent();
  }

  /// Fill tool (Phase 6): fills the closed stroke tapped at [point] - either
  /// on its boundary or inside its interior.
  Future<void> fillAt(Offset point, int fillColorValue) async {
    for (final stroke in state.strokes) {
      if (!stroke.isClosed && stroke.shape == null) continue;
      final List<Offset> pts = stroke.points.map((p) => Offset(p.x, p.y)).toList();
      if (pts.length < 3) continue;
      if (LassoMath.nearPolyline(pts, point, 24) ||
          LassoMath.containsPoint(pts, point)) {
        await fillStroke(stroke.id, fillColorValue);
        return;
      }
    }
  }

  Future<void> scaleSelection(double factor) async {
    final Set<String> ids = state.selectedStrokeIds;
    if (ids.isEmpty || factor <= 0) return;
    final Offset center = _selectionCenter();
    _pushUndo(state.strokes, state.stickers);
    final List<StrokeModel> updated = state.strokes.map((s) {
      if (!ids.contains(s.id)) return s;
      return s.copyWith(
        points: s.points
            .map((p) {
              final Offset scaled = center + (Offset(p.x, p.y) - center) * factor;
              return StrokePoint(x: scaled.dx, y: scaled.dy, pressure: p.pressure);
            })
            .toList(),
        thickness: s.thickness * factor,
      );
    }).toList();
    state = state.copyWith(strokes: updated);
    for (final stroke in updated) {
      if (ids.contains(stroke.id)) await _persistence.saveStroke(stroke);
    }
  }

  Future<void> recolorSelection(int colorValue) async {
    final Set<String> ids = state.selectedStrokeIds;
    if (ids.isEmpty) return;
    _pushUndo(state.strokes, state.stickers);
    final List<StrokeModel> updated = state.strokes.map((s) {
      if (!ids.contains(s.id)) return s;
      return s.copyWith(colorValue: colorValue);
    }).toList();
    state = state.copyWith(strokes: updated);
    for (final stroke in updated) {
      if (ids.contains(stroke.id)) await _persistence.saveStroke(stroke);
    }
  }

  /// Adds already-built copies of strokes (duplicate action in the lasso bar).
  Future<void> duplicateStrokes(List<StrokeModel> copies) async {
    if (copies.isEmpty) return;
    _pushUndo(state.strokes, state.stickers);
    final List<StrokeModel> updated = <StrokeModel>[...state.strokes, ...copies];
    state = state.copyWith(strokes: updated);
    for (final copy in copies) {
      await _persistence.saveStroke(copy);
    }
    await _persistContent();
  }

  Future<void> deleteSelection() async {
    final Set<String> ids = state.selectedStrokeIds;
    if (ids.isEmpty) return;
    _pushUndo(state.strokes, state.stickers);
    state = state.copyWith(
      strokes: state.strokes.where((s) => !ids.contains(s.id)).toList(),
      selectedStrokeIds: const <String>{},
    );
    await _persistContent();
  }

  Offset _selectionCenter() {
    double x = 0, y = 0;
    int count = 0;
    for (final stroke in state.strokes) {
      if (!state.selectedStrokeIds.contains(stroke.id)) continue;
      for (final p in stroke.points) {
        x += p.x;
        y += p.y;
        count++;
      }
    }
    if (count == 0) return Offset.zero;
    return Offset(x / count, y / count);
  }

  // ---------------------------------------------------------------------------
  // Stickers (Phase 6)
  // ---------------------------------------------------------------------------
  Future<void> addSticker(StickerInstanceModel sticker) async {
    _pushUndo(state.strokes, state.stickers);
    state = state.copyWith(stickers: <StickerInstanceModel>[...state.stickers, sticker]);
    await _persistContent();
  }

  Future<void> updateSticker(String stickerId, {
    double? x,
    double? y,
    double? scale,
    double? rotation,
  }) async {
    final List<StickerInstanceModel> updated = state.stickers.map((s) {
      if (s.id != stickerId) return s;
      return s.copyWith(
        x: x ?? s.x,
        y: y ?? s.y,
        scale: scale ?? s.scale,
        rotation: rotation ?? s.rotation,
      );
    }).toList();
    state = state.copyWith(stickers: updated);
    await _persistContent();
  }

  Future<void> removeSticker(String stickerId) async {
    _pushUndo(state.strokes, state.stickers);
    state = state.copyWith(
      stickers: state.stickers.where((s) => s.id != stickerId).toList(),
    );
    await _persistContent();
  }

  // ---------------------------------------------------------------------------
  // Paper template (Phase 4)
  // ---------------------------------------------------------------------------
  Future<void> setPaperTemplate(String templateId) async {
    final PageModel? page = state.page;
    if (page == null) return;
    final PageModel updated = page.copyWith(paperTemplateId: templateId);
    state = state.copyWith(page: () => updated);
    await _persistence.savePage(updated);
  }

  // ---------------------------------------------------------------------------
  // Fill tool (Phase 6): fill a closed stroke with the current color.
  // ---------------------------------------------------------------------------
  Future<void> fillStroke(String strokeId, int fillColorValue) async {
    final List<StrokeModel> updated = state.strokes.map((s) {
      if (s.id != strokeId) return s;
      return s.copyWith(
        isClosed: true,
        fillColorValue: () => fillColorValue,
      );
    }).toList();
    StrokeModel? changed;
    for (final stroke in updated) {
      if (stroke.id == strokeId) {
        changed = stroke;
        break;
      }
    }
    if (changed == null) return;
    _pushUndo(state.strokes, state.stickers);
    state = state.copyWith(strokes: updated);
    await _persistence.saveStroke(changed);
  }

  Future<void> clearPage() async {
    if (state.strokes.isEmpty && state.stickers.isEmpty) return;
    _pushUndo(state.strokes, state.stickers);
    state = state.copyWith(
      strokes: const <StrokeModel>[],
      stickers: const <StickerInstanceModel>[],
      selectedStrokeIds: const <String>{},
      pendingStroke: () => null,
    );
    await _persistContent();
  }
}

/// Per-page canvas provider (PLAN.md Section 2 - canvasProvider). Not
/// auto-disposed, so undo stacks survive swiping between pages in book mode.
final canvasProvider =
    StateNotifierProvider.family<CanvasNotifier, CanvasState, String>((ref, pageId) {
  return CanvasNotifier(pageId, ref.watch(canvasRepositoryProvider));
});
