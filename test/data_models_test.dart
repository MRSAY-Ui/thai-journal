import 'dart:io';
import 'dart:typed_data';

import 'package:appnote/core/services/hive_service.dart';
import 'package:appnote/data/models/app_settings_model.dart';
import 'package:appnote/data/models/audio_entry_model.dart';
import 'package:appnote/data/models/book_cover_model.dart';
import 'package:appnote/data/models/folder_model.dart';
import 'package:appnote/data/models/mood_entry_model.dart';
import 'package:appnote/data/models/notebook_model.dart';
import 'package:appnote/data/models/page_model.dart';
import 'package:appnote/data/models/paper_template_model.dart';
import 'package:appnote/data/models/sticker_instance_model.dart';
import 'package:appnote/data/models/stroke_model.dart';
import 'package:appnote/data/models/tab_session_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  const String testBoxName = 'model_roundtrip_tests';

  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('appnote_models_test');
    Hive.init(tempDir.path);
    HiveService.registerAdapters();
  });

  tearDownAll(() async {
    await Hive.deleteBoxFromDisk(testBoxName);
    await Hive.close();
  });

  /// Puts [value] under [key] in a fresh box, reads it back, and returns it.
  Future<dynamic> roundTrip(String key, dynamic value) async {
    final box = await Hive.openBox<dynamic>(testBoxName);
    await box.put(key, value);
    final loaded = box.get(key);
    await box.close();
    return loaded;
  }

  group('Hive TypeID registry (PLAN.md Section 2)', () {
    test('registers all 11 adapters without conflict', () {
      expect(Hive.isAdapterRegistered(1), isTrue); // PageModel
      expect(Hive.isAdapterRegistered(2), isTrue); // StrokeModel
      expect(Hive.isAdapterRegistered(3), isTrue); // PaperTemplateModel
      expect(Hive.isAdapterRegistered(4), isTrue); // MoodEntryModel
      expect(Hive.isAdapterRegistered(6), isTrue); // AppSettingsModel
      expect(Hive.isAdapterRegistered(10), isTrue); // FolderModel
      expect(Hive.isAdapterRegistered(11), isTrue); // NotebookModel
      expect(Hive.isAdapterRegistered(12), isTrue); // BookCoverModel
      expect(Hive.isAdapterRegistered(13), isTrue); // TabSessionModel
      expect(Hive.isAdapterRegistered(14), isTrue); // AudioEntryModel
      expect(Hive.isAdapterRegistered(15), isTrue); // StickerInstanceModel
    });
  });

  group('FolderModel (TypeID 10)', () {
    test('round-trips nested structure', () async {
      final model = FolderModel.leaf(id: 'f1', nameTh: 'ไดอารี่', emojiIcon: '📔')
          .copyWith(subFolderIds: ['f2'], notebookIds: ['n1'], color: 0xFFE07A5F);
      final loaded = await roundTrip('folder', model) as FolderModel;
      expect(loaded.id, 'f1');
      expect(loaded.nameTh, 'ไดอารี่');
      expect(loaded.parentId, isNull);
      expect(loaded.subFolderIds, ['f2']);
      expect(loaded.notebookIds, ['n1']);
      expect(loaded.color, 0xFFE07A5F);
      expect(loaded.emojiIcon, '📔');
    });
  });

  group('BookCoverModel (TypeID 12)', () {
    test('round-trips defaults and custom values', () async {
      final model = BookCoverModel.defaults().copyWith(
        textureId: 'blackboard',
        baseColor: 0xFF1C1C1E,
        titleFont: 'Charm',
        bannerStyle: 'top',
        stickerIdsOnCover: ['s1', 's2'],
      );
      final loaded = await roundTrip('cover', model) as BookCoverModel;
      expect(loaded.textureId, 'blackboard');
      expect(loaded.baseColor, 0xFF1C1C1E);
      expect(loaded.titleFont, 'Charm');
      expect(loaded.bannerStyle, 'top');
      expect(loaded.stickerIdsOnCover, ['s1', 's2']);
    });
  });

  group('NotebookModel (TypeID 11)', () {
    test('round-trips with embedded BookCoverModel', () async {
      final createdAt = DateTime(2026, 8, 13, 9, 30);
      final model = NotebookModel.newNotebook(
        id: 'nb1',
        titleTh: 'บันทึกการเดินทาง',
        cover: BookCoverModel.defaults(),
        firstPageId: 'p1',
        createdAt: createdAt,
      ).copyWith(tags: ['เที่ยว'], isFavorite: true);
      final loaded = await roundTrip('notebook', model) as NotebookModel;
      expect(loaded.id, 'nb1');
      expect(loaded.titleTh, 'บันทึกการเดินทาง');
      expect(loaded.pageIds, ['p1']);
      expect(loaded.tags, ['เที่ยว']);
      expect(loaded.isFavorite, isTrue);
      expect(loaded.createdAt, createdAt);
      // Nested registered model deserialized through its own adapter.
      expect(loaded.cover.textureId, 'kraft');
      expect(loaded.cover.titleFont, 'Mali');
    });
  });

  group('PageModel (TypeID 1)', () {
    test('round-trips stroke ids and nested stickers', () async {
      final sticker = StickerInstanceModel(
        id: 'st1',
        packId: 'cute',
        assetPath: 'cute/heart.png',
        x: 12.5,
        y: 34.75,
        scale: 0.8,
        rotation: 0.35,
        pageId: 'p1',
        type: StickerType.sticker.wire,
      );
      final model = PageModel(
        id: 'p1',
        notebookId: 'nb1',
        index: 2,
        strokeIds: ['s1', 's2', 's3'],
        stickerInstances: [sticker],
        paperTemplateId: 'paper_cornell',
        backgroundTexture: 'sepia-grain',
      );
      final loaded = await roundTrip('page', model) as PageModel;
      expect(loaded.id, 'p1');
      expect(loaded.notebookId, 'nb1');
      expect(loaded.index, 2);
      expect(loaded.strokeIds, ['s1', 's2', 's3']);
      expect(loaded.paperTemplateId, 'paper_cornell');
      expect(loaded.backgroundTexture, 'sepia-grain');
      expect(loaded.stickerInstances, hasLength(1));
      expect(loaded.stickerInstances.first.id, 'st1');
      expect(loaded.stickerInstances.first.assetPath, 'cute/heart.png');
      expect(loaded.stickerInstances.first.x, closeTo(12.5, 1e-9));
      expect(loaded.stickerInstances.first.rotation, closeTo(0.35, 1e-9));
    });
  });

  group('StrokeModel (TypeID 2)', () {
    test('round-trips points, pressure and fill color', () async {
      final model = StrokeModel(
        id: 's1',
        points: const [
          StrokePoint(x: 1, y: 2, pressure: 0.2),
          StrokePoint(x: 3, y: 4, pressure: 0.9),
        ],
        penType: PenType.brushCalligraphy.wire,
        colorValue: 0xFFE07A5F,
        thickness: 4.0,
        timestampMs: 12345,
        isClosed: true,
        fillColorValue: 0xFFFFD166,
      );
      final loaded = await roundTrip('stroke', model) as StrokeModel;
      expect(loaded.id, 's1');
      expect(loaded.points, hasLength(2));
      expect(loaded.points.first.x, closeTo(1, 1e-9));
      expect(loaded.points.first.y, closeTo(2, 1e-9));
      expect(loaded.points.first.pressure, closeTo(0.2, 1e-9));
      expect(loaded.pen, PenType.brushCalligraphy);
      expect(loaded.colorValue, 0xFFE07A5F);
      expect(loaded.thickness, closeTo(4.0, 1e-9));
      expect(loaded.timestampMs, 12345);
      expect(loaded.isClosed, isTrue);
      expect(loaded.fillColorValue, 0xFFFFD166);
    });
  });

  group('PaperTemplateModel (TypeID 3)', () {
    test('round-trips hyperlink regions', () async {
      final model = PaperTemplateModel(
        id: 'paper_planner',
        nameTh: 'วางแผน',
        type: PaperTemplateType.planner.wire,
        isHyperlinked: true,
        linkRegions: const [
          LinkRegion(id: 'l1', x: 0, y: 0, width: 100, height: 40, targetPageIndex: 1),
        ],
      );
      final loaded = await roundTrip('paper', model) as PaperTemplateModel;
      expect(loaded.id, 'paper_planner');
      expect(loaded.isHyperlinked, isTrue);
      expect(loaded.templateType, PaperTemplateType.planner);
      expect(loaded.linkRegions, hasLength(1));
      expect(loaded.linkRegions.first.targetPageIndex, 1);
      expect(loaded.linkRegions.first.width, closeTo(100, 1e-9));
    });
  });

  group('MoodEntryModel (TypeID 4)', () {
    test('round-trips emoji mood and Thai note', () async {
      final model = MoodEntryModel(
        id: 'm1',
        date: DateTime(2026, 8, 13),
        mood: MoodType.loved.wire,
        emoji: MoodType.loved.emoji,
        noteTextTh: 'วันนี้มีความสุขมาก',
      );
      final loaded = await roundTrip('mood', model) as MoodEntryModel;
      expect(loaded.id, 'm1');
      expect(loaded.date, DateTime(2026, 8, 13));
      expect(loaded.moodType, MoodType.loved);
      expect(loaded.emoji, '🥰');
      expect(loaded.noteTextTh, 'วันนี้มีความสุขมาก');
    });
  });

  group('AppSettingsModel (TypeID 6)', () {
    test('defaults are warm mode per PLAN.md Phase 1', () {
      final defaults = AppSettingsModel.defaults();
      expect(defaults.mode, AppThemeMode.warm);
      expect(defaults.fontFamily, 'Sarabun');
      expect(defaults.defaultPenType, 'ballpoint');
      expect(defaults.hapticsEnabled, isTrue);
      expect(defaults.language, 'th');
      expect(defaults.buddhistEraEnabled, isTrue);
    });

    test('round-trips all fields', () async {
      final model = AppSettingsModel.defaults().copyWith(
        themeMode: AppThemeMode.dark.wire,
        fontFamily: 'Mali',
        defaultPenType: 'fountain',
        hapticsEnabled: false,
        buddhistEraEnabled: false,
      );
      final loaded = await roundTrip('settings', model) as AppSettingsModel;
      expect(loaded.mode, AppThemeMode.dark);
      expect(loaded.fontFamily, 'Mali');
      expect(loaded.defaultPenType, 'fountain');
      expect(loaded.hapticsEnabled, isFalse);
      expect(loaded.language, 'th');
      expect(loaded.buddhistEraEnabled, isFalse);
    });
  });

  group('TabSessionModel (TypeID 13)', () {
    test('round-trips open tabs and active page', () async {
      final model = TabSessionModel(
        openNotebookIds: ['nb1', 'nb2'],
        activeNotebookId: 'nb2',
        activePageIndex: 3,
      );
      final loaded = await roundTrip('tabs', model) as TabSessionModel;
      expect(loaded.openNotebookIds, ['nb1', 'nb2']);
      expect(loaded.activeNotebookId, 'nb2');
      expect(loaded.activePageIndex, 3);
    });

    test('empty session has no active notebook', () {
      final empty = TabSessionModel.empty();
      expect(empty.openNotebookIds, isEmpty);
      expect(empty.activeNotebookId, isNull);
      expect(empty.activePageIndex, 0);
    });
  });

  group('AudioEntryModel (TypeID 14)', () {
    test('round-trips audio blob and stroke timeline', () async {
      final model = AudioEntryModel(
        id: 'a1',
        notebookId: 'nb1',
        pageId: 'p1',
        durationMs: 42000,
        audioBlob: Uint8List.fromList([1, 2, 3, 4, 5, 250, 251]),
        strokeTimeline: const [
          StrokeTimelineEntry(strokeId: 's1', startMs: 0, endMs: 1200),
          StrokeTimelineEntry(strokeId: 's2', startMs: 1500, endMs: 3000),
        ],
      );
      final loaded = await roundTrip('audio', model) as AudioEntryModel;
      expect(loaded.id, 'a1');
      expect(loaded.pageId, 'p1');
      expect(loaded.durationMs, 42000);
      expect(loaded.audioBlob, [1, 2, 3, 4, 5, 250, 251]);
      expect(loaded.strokeTimeline, hasLength(2));
      expect(loaded.strokeTimeline.first.strokeId, 's1');
      expect(loaded.strokeTimeline.first.endMs, 1200);
      expect(loaded.strokeTimeline.last.startMs, 1500);
    });
  });

  group('StickerInstanceModel (TypeID 15)', () {
    test('round-trips washi tape instance', () async {
      final model = StickerInstanceModel(
        id: 'w1',
        packId: 'washi',
        assetPath: 'washi/blue-tape.png',
        x: -20,
        y: 5.5,
        scale: 1.25,
        rotation: -0.5,
        pageId: 'p1',
        type: StickerType.washi.wire,
      );
      final loaded = await roundTrip('sticker', model) as StickerInstanceModel;
      expect(loaded.id, 'w1');
      expect(loaded.packId, 'washi');
      expect(loaded.x, closeTo(-20, 1e-9));
      expect(loaded.y, closeTo(5.5, 1e-9));
      expect(loaded.scale, closeTo(1.25, 1e-9));
      expect(loaded.rotation, closeTo(-0.5, 1e-9));
      expect(loaded.stickerType, StickerType.washi);
    });
  });
}
