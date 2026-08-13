import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import 'package:appnote/core/utils/ink_engine.dart';
import 'package:appnote/core/utils/shape_detector.dart';
import 'package:appnote/data/models/audio_entry_model.dart';
import 'package:appnote/data/models/book_cover_model.dart';
import 'package:appnote/data/models/folder_model.dart';
import 'package:appnote/data/models/mood_entry_model.dart';
import 'package:appnote/data/models/notebook_model.dart';
import 'package:appnote/data/models/page_model.dart';
import 'package:appnote/data/models/sticker_instance_model.dart';
import 'package:appnote/data/models/stroke_model.dart';
import 'package:appnote/presentation/providers/canvas_provider.dart';

/// Sets up an in-memory Hive box used by CanvasPersistence fakes.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // ---------------------------------------------------------------------------
  // InkEngine
  // ---------------------------------------------------------------------------
  group('InkEngine', () {
    test('pressureForVelocity: slow strokes press harder', () {
      final double slow = InkEngine.pressureForVelocity(0.1);
      final double fast = InkEngine.pressureForVelocity(3.0);
      expect(slow, greaterThan(fast));
      expect(slow, lessThanOrEqualTo(1.0));
      expect(fast, greaterThanOrEqualTo(0.15));
    });

    test('simulatePressure tapers interior points from velocity', () {
      final raw = <StrokePoint>[
        StrokePoint(x: 0, y: 0),
        StrokePoint(x: 10, y: 0),
        StrokePoint(x: 20, y: 0),
        StrokePoint(x: 30, y: 0),
        StrokePoint(x: 40, y: 0),
      ];
      final result = InkEngine.simulatePressure(raw);
      expect(result.length, raw.length);
      // First/last keep the default pressure.
      expect(result.first.pressure, InkEngine.defaultPressure);
      expect(result.last.pressure, InkEngine.defaultPressure);
      // All pressures are within range.
      for (final p in result) {
        expect(p.pressure, inInclusiveRange(0.0, 1.0));
      }
    });

    test('shouldKeepPoint drops dense samples', () {
      final points = <StrokePoint>[StrokePoint(x: 0, y: 0)];
      expect(InkEngine.shouldKeepPoint(const Offset(0.5, 0.5), points), isFalse);
      expect(InkEngine.shouldKeepPoint(const Offset(10, 0), points), isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // ShapeDetector
  // ---------------------------------------------------------------------------
  group('ShapeDetector', () {
    test('detects a rectangle from four near-right-angle corners', () {
      final points = <Offset>[
        const Offset(0, 0),
        const Offset(100, 0),
        const Offset(100, 80),
        const Offset(0, 80),
        const Offset(0, 0),
      ];
      final result = ShapeDetector.snap(points);
      expect(result, isNotNull);
      expect(result!.type, ShapeType.rectangle);
    });

    test('detects a circle from a round loop', () {
      final points = <Offset>[];
      for (int i = 0; i <= 40; i++) {
        final double angle = i / 40 * math.pi * 2;
        points.add(Offset(50 + 30 * math.cos(angle), 50 + 30 * math.sin(angle)));
      }
      final result = ShapeDetector.snap(points);
      expect(result, isNotNull);
      expect(result!.type, ShapeType.circle);
    });

    test('does not snap a scribble', () {
      final points = <Offset>[
        const Offset(0, 0),
        const Offset(5, 12),
        const Offset(3, 30),
        const Offset(40, 20),
        const Offset(10, 60),
        const Offset(70, 5),
      ];
      final result = ShapeDetector.snap(points);
      // Either null or a line/polygon - never a perfect circle/rect.
      if (result != null) {
        expect(result.type, isNot(ShapeType.circle));
        expect(result.type, isNot(ShapeType.rectangle));
      }
    });
  });

  // ---------------------------------------------------------------------------
  // CanvasNotifier (in-memory fake persistence)
  // ---------------------------------------------------------------------------
  group('CanvasNotifier', () {
    late CanvasNotifier notifier;

    setUp(() {
      notifier = CanvasNotifier('page-1', _FakeCanvasPersistence());
    });

    test('draws a stroke and commits it', () async {
      notifier.startStroke(
        point: const Offset(10, 10),
        penType: PenType.ballpoint,
        colorValue: 0xFF1D1D1F,
        thickness: 2.0,
        timestampMs: 0,
      );
      notifier.extendStroke(const Offset(20, 20));
      notifier.extendStroke(const Offset(30, 20));
      await notifier.endStroke(point: const Offset(40, 20), endTimestampMs: 100);

      expect(notifier.state.strokes.length, 1);
      expect(notifier.state.pendingStroke, isNull);
      final stroke = notifier.state.strokes.single;
      expect(stroke.points.length, greaterThanOrEqualTo(2));
      expect(stroke.colorValue, 0xFF1D1D1F);
      expect(notifier.state.canUndo, isTrue);
    });

    test('undo/redo restores stroke content', () async {
      notifier.startStroke(point: const Offset(0, 0), penType: PenType.pencil,
          colorValue: 0xFF111111, thickness: 1.0, timestampMs: 0);
      await notifier.endStroke(point: const Offset(5, 5), endTimestampMs: 10);

      await notifier.undo();
      expect(notifier.state.strokes, isEmpty);
      expect(notifier.state.canRedo, isTrue);

      await notifier.redo();
      expect(notifier.state.strokes.length, 1);
    });

    test('lasso selection move updates stroke positions', () async {
      notifier.startStroke(point: const Offset(0, 0), penType: PenType.ballpoint,
          colorValue: 0xFF000000, thickness: 2.0, timestampMs: 0);
      await notifier.endStroke(point: const Offset(10, 0), endTimestampMs: 5);

      notifier.selectStrokes(<String>{notifier.state.strokes.single.id});
      notifier.moveSelection(const Offset(5, 5));
      await notifier.commitSelectionMove();

      final stroke = notifier.state.strokes.single;
      expect(stroke.points.first.x, 5);
      expect(stroke.points.first.y, 5);
    });

    test('eraseAlong removes strokes on the path', () async {
      notifier.startStroke(point: const Offset(0, 0), penType: PenType.ballpoint,
          colorValue: 0xFF000000, thickness: 2.0, timestampMs: 0);
      await notifier.endStroke(point: const Offset(50, 0), endTimestampMs: 5);

      // Erase along the same line the stroke was drawn on.
      await notifier.eraseAlong(<Offset>[const Offset(0, 0), const Offset(50, 0)], 10);
      expect(notifier.state.strokes, isEmpty);
    });

    test('fillAt fills a closed shape stroke', () async {
      // Draw a rectangle while holding still >= 500ms so the shape engine
      // snaps it (closed), then fill inside it.
      notifier.startStroke(point: const Offset(0, 0), penType: PenType.ballpoint,
          colorValue: 0xFF000000, thickness: 2.0, timestampMs: 0);
      notifier.extendStroke(const Offset(100, 0));
      notifier.extendStroke(const Offset(100, 80));
      notifier.extendStroke(const Offset(0, 80));
      await notifier.endStroke(point: const Offset(0, 0), endTimestampMs: 600);

      expect(notifier.state.strokes.single.shape, ShapeType.rectangle);
      await notifier.fillAt(const Offset(50, 40), 0xFF2A9D8F);
      expect(notifier.state.strokes.single.fillColorValue, 0xFF2A9D8F);
    });

    test('sticker add/update/remove round-trips', () async {
      final sticker = StickerInstanceModel(
        id: 's1',
        packId: 'emoji',
        assetPath: 'emoji:😊',
        x: 10,
        y: 20,
        scale: 1.0,
        rotation: 0,
        pageId: 'page-1',
        type: 'emoji',
      );
      await notifier.addSticker(sticker);
      expect(notifier.state.stickers.length, 1);

      await notifier.updateSticker('s1', x: 40, y: 60);
      expect(notifier.state.stickers.single.x, 40);
      expect(notifier.state.stickers.single.y, 60);

      await notifier.removeSticker('s1');
      expect(notifier.state.stickers, isEmpty);
    });

    test('duplicateStrokes copies selected strokes', () async {
      notifier.startStroke(point: const Offset(0, 0), penType: PenType.ballpoint,
          colorValue: 0xFF000000, thickness: 2.0, timestampMs: 0);
      await notifier.endStroke(point: const Offset(10, 0), endTimestampMs: 5);

      final original = notifier.state.strokes.single;
      await notifier.duplicateStrokes(<StrokeModel>[
        original.copyWith(
          id: 'copy-1',
          points: original.points
              .map((p) => StrokePoint(x: p.x + 24, y: p.y + 24, pressure: p.pressure))
              .toList(),
        ),
      ]);
      expect(notifier.state.strokes.length, 2);
    });

    test('clearPage wipes strokes and stickers (undoable)', () async {
      notifier.startStroke(point: const Offset(0, 0), penType: PenType.ballpoint,
          colorValue: 0xFF000000, thickness: 2.0, timestampMs: 0);
      await notifier.endStroke(point: const Offset(10, 0), endTimestampMs: 5);
      await notifier.clearPage();
      expect(notifier.state.strokes, isEmpty);
      expect(notifier.state.canUndo, isTrue);
    });
  });

  // ---------------------------------------------------------------------------
  // Backup round-trip (JSON <-> models)
  // ---------------------------------------------------------------------------
  group('Backup JSON round-trip', () {
    test('StrokeModel toJson/fromJson preserves shapeType', () {
      final stroke = StrokeModel(
        id: 'st1',
        points: const <StrokePoint>[StrokePoint(x: 1, y: 2, pressure: 0.8)],
        penType: PenType.fountain.wire,
        colorValue: 0xFF3D5A80,
        thickness: 2.5,
        timestampMs: 1234,
        isClosed: true,
        fillColorValue: 0xFF2A9D8F,
        shapeType: ShapeType.circle.wire,
      );
      final restored = StrokeModel.fromJson(stroke.toJson());
      expect(restored.id, stroke.id);
      expect(restored.shape, ShapeType.circle);
      expect(restored.fillColorValue, 0xFF2A9D8F);
      expect(restored.points.single.pressure, 0.8);
    });

    test('PageModel round-trip keeps stickers + paper', () {
      final page = PageModel(
        id: 'p1',
        notebookId: 'nb1',
        index: 0,
        strokeIds: const <String>['s1'],
        stickerInstances: <StickerInstanceModel>[
          StickerInstanceModel(
            id: 'k1',
            packId: 'emoji',
            assetPath: 'emoji:⭐',
            x: 5,
            y: 6,
            scale: 1.5,
            rotation: 0.2,
            pageId: 'p1',
            type: 'emoji',
          ),
        ],
        paperTemplateId: 'paper_grid',
        backgroundTexture: 'linen',
      );
      final restored = PageModel.fromJson(page.toJson());
      expect(restored.paperTemplateId, 'paper_grid');
      expect(restored.backgroundTexture, 'linen');
      expect(restored.stickerInstances.single.assetPath, 'emoji:⭐');
    });

    test('AudioEntryModel round-trips base64 blob', () {
      final bytes = Uint8List.fromList(<int>[1, 2, 3, 4, 5]);
      final entry = AudioEntryModel(
        id: 'a1',
        notebookId: 'nb1',
        pageId: 'p1',
        durationMs: 5000,
        audioBlob: bytes,
        strokeTimeline: const <StrokeTimelineEntry>[
          StrokeTimelineEntry(strokeId: 's1', startMs: 0, endMs: 400),
        ],
      );
      final restored = AudioEntryModel.fromJson(entry.toJson());
      expect(restored.audioBlob, bytes);
      expect(restored.strokeTimeline.single.strokeId, 's1');
    });

    test('Notebook/Folder/Cover/Mood round-trip', () {
      final notebook = NotebookModel(
        id: 'nb1',
        titleTh: 'ไดอารี่',
        cover: BookCoverModel.defaults(),
        pageIds: const <String>['p1'],
        tags: const <String>['งาน'],
        isFavorite: true,
        createdAt: DateTime(2026, 8, 13),
      );
      final restoredNb = NotebookModel.fromJson(notebook.toJson());
      expect(restoredNb.titleTh, 'ไดอารี่');
      expect(restoredNb.isFavorite, isTrue);
      expect(restoredNb.tags, contains('งาน'));

      final folder = FolderModel(
        id: 'f1',
        nameTh: 'สมุดงาน',
        parentId: null,
        subFolderIds: const <String>[],
        notebookIds: const <String>['nb1'],
        color: 0xFF8ECAE6,
        emojiIcon: '📚',
      );
      final restoredFolder = FolderModel.fromJson(folder.toJson());
      expect(restoredFolder.nameTh, 'สมุดงาน');
      expect(restoredFolder.notebookIds, contains('nb1'));

      final mood = MoodEntryModel(
        id: 'm1',
        date: DateTime(2026, 8, 13),
        mood: MoodType.happy.wire,
        emoji: MoodType.happy.emoji,
        noteTextTh: 'วันนี้ดีมาก',
      );
      final restoredMood = MoodEntryModel.fromJson(mood.toJson());
      expect(restoredMood.moodType, MoodType.happy);
      expect(restoredMood.noteTextTh, 'วันนี้ดีมาก');
    });
  });
}

/// Pure in-memory fake for CanvasPersistence (no Hive I/O - safe in the
/// fake-async widget-test zone; real persistence is covered by the
/// data-model tests).
class _FakeCanvasPersistence implements CanvasPersistence {
  final Map<String, PageModel> _pages = <String, PageModel>{};
  final Map<String, StrokeModel> _strokes = <String, StrokeModel>{};

  @override
  PageModel? loadPage(String pageId) => _pages[pageId];

  @override
  StrokeModel? loadStroke(String strokeId) => _strokes[strokeId];

  @override
  Future<void> savePage(PageModel page) async {
    _pages[page.id] = page;
  }

  @override
  Future<void> saveStroke(StrokeModel stroke) async {
    _strokes[stroke.id] = stroke;
  }
}

