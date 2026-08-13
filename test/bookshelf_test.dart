import 'dart:io';

import 'package:appnote/app.dart';
import 'package:appnote/core/services/hive_service.dart';
import 'package:appnote/data/models/book_cover_model.dart';
import 'package:appnote/data/models/folder_model.dart';
import 'package:appnote/data/models/notebook_model.dart';
import 'package:appnote/data/models/page_model.dart';
import 'package:appnote/data/repositories/bookshelf_repository.dart';
import 'package:appnote/presentation/features/bookshelf/widgets/notebook_grid.dart';
import 'package:appnote/presentation/providers/bookshelf_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  setUpAll(() async {
    final tempDir = await Directory.systemTemp.createTemp('appnote_bookshelf_test');
    Hive.init(tempDir.path);
    HiveService.registerAdapters();
    await HiveService.openBoxes();
  });

  setUp(() async {
    // Isolate each test from the previous one.
    await HiveService.folderBox.clear();
    await HiveService.notebookBox.clear();
    await HiveService.pageBox.clear();
  });

  tearDownAll(() async {
    await Hive.close();
  });

  // ---------------------------------------------------------------------------
  // Repository
  // ---------------------------------------------------------------------------
  group('BookshelfRepository', () {
    test('persists folders, notebooks and pages to Hive', () async {
      final repo = BookshelfRepository();
      final notifier = BookshelfNotifier(repo);
      await pumpEventQueue();

      await notifier.createFolder(nameTh: 'ไดอารี่', color: 0xFFE07A5F, emojiIcon: '📔');
      await notifier.createNotebook(
        titleTh: 'บันทึกความทรงจำ',
        cover: BookCoverModel.defaults(),
      );

      // Fresh repository reads straight from the boxes -> persisted.
      final fresh = BookshelfRepository();
      expect(fresh.loadFolders(), hasLength(1));
      expect(fresh.loadFolders().first.nameTh, 'ไดอารี่');
      expect(fresh.loadNotebooks(), hasLength(1));
      expect(fresh.loadNotebooks().first.titleTh, 'บันทึกความทรงจำ');
      // The first blank page was created with the notebook.
      expect(HiveService.pageBox.length, 1);
    });
  });

  // ---------------------------------------------------------------------------
  // Notifier
  // ---------------------------------------------------------------------------
  group('BookshelfNotifier', () {
    late BookshelfNotifier notifier;

    setUp(() {
      notifier = BookshelfNotifier(BookshelfRepository());
    });

    Future<void> settle() async {
      await pumpEventQueue();
    }

    test('createFolder adds a root folder', () async {
      await notifier.createFolder(nameTh: 'งาน', color: 0xFF3D5A80, emojiIcon: '🗂️');
      await settle();
      expect(notifier.state.rootFolders, hasLength(1));
      expect(notifier.state.rootFolders.first.nameTh, 'งาน');
      expect(notifier.state.childrenOf(null), hasLength(1));
    });

    test('nested folders update the parent', () async {
      await notifier.createFolder(nameTh: 'A', color: 0xFFE07A5F, emojiIcon: '📁');
      await settle();
      final root = notifier.state.rootFolders.first;

      await notifier.createFolder(
        nameTh: 'B',
        color: 0xFFF2CC8F,
        emojiIcon: '📔',
        parentId: root.id,
      );
      await settle();

      final child = notifier.state.childrenOf(root.id).single;
      final updatedRoot = notifier.state.folderById(root.id)!;
      expect(updatedRoot.subFolderIds, [child.id]);
      expect(child.parentId, root.id);
    });

    test('createNotebook at root creates page and is visible', () async {
      await notifier.createNotebook(
        titleTh: 'ไดอารี่',
        cover: BookCoverModel.defaults(),
      );
      await settle();

      final state = notifier.state;
      expect(state.notebooks, hasLength(1));
      expect(state.visibleNotebooks.single.titleTh, 'ไดอารี่');
      expect(state.notebooks.single.pageIds, hasLength(1));
      expect(HiveService.pageBox.get(state.notebooks.single.pageIds.first), isNotNull);
    });

    test('createNotebook inside a folder updates folder.notebookIds', () async {
      await notifier.createFolder(nameTh: 'F', color: 0xFF81B29A, emojiIcon: '📁');
      await settle();
      final folder = notifier.state.rootFolders.first;

      await notifier.createNotebook(
        titleTh: 'ในโฟลเดอร์',
        cover: BookCoverModel.defaults(),
        folderId: folder.id,
      );
      await settle();

      final updated = notifier.state.folderById(folder.id)!;
      expect(updated.notebookIds, hasLength(1));
      expect(notifier.state.notebooksIn(folder.id), hasLength(1));
      // Root level should not include it.
      expect(notifier.state.notebooksIn(null), isEmpty);
    });

    test('toggleFavorite persists', () async {
      await notifier.createNotebook(titleTh: 'N', cover: BookCoverModel.defaults());
      await settle();
      final id = notifier.state.notebooks.single.id;

      await notifier.toggleFavorite(id);
      await settle();
      expect(notifier.state.notebookById(id)!.isFavorite, isTrue);

      await notifier.toggleFavorite(id);
      await settle();
      expect(notifier.state.notebookById(id)!.isFavorite, isFalse);
    });

    test('addTag and removeTag', () async {
      await notifier.createNotebook(titleTh: 'N', cover: BookCoverModel.defaults());
      await settle();
      final id = notifier.state.notebooks.single.id;

      await notifier.addTag(id, 'เที่ยว');
      await notifier.addTag(id, 'เที่ยว'); // duplicate ignored
      await settle();
      expect(notifier.state.notebookById(id)!.tags, ['เที่ยว']);
      expect(notifier.state.allTags, ['เที่ยว']);

      await notifier.removeTag(id, 'เที่ยว');
      await settle();
      expect(notifier.state.notebookById(id)!.tags, isEmpty);
      expect(notifier.state.allTags, isEmpty);
    });

    test('search filters by title and by tag', () async {
      await notifier.createNotebook(titleTh: 'สมุดงาน', cover: BookCoverModel.defaults());
      await notifier.createNotebook(titleTh: 'ไดอารี่', cover: BookCoverModel.defaults());
      await settle();
      final workId = notifier.state.notebooks.first.id;
      await notifier.addTag(workId, 'โปรเจกต์');
      await settle();

      notifier.setSearch('งาน');
      await settle();
      expect(notifier.state.visibleNotebooks.map((n) => n.titleTh), ['สมุดงาน']);

      notifier.setSearch('โปรเจกต์');
      await settle();
      expect(notifier.state.visibleNotebooks.map((n) => n.titleTh), ['สมุดงาน']);

      notifier.setSearch('ไม่มีอะไร');
      await settle();
      expect(notifier.state.visibleNotebooks, isEmpty);
    });

    test('activeTag and favoritesOnly filters', () async {
      await notifier.createNotebook(titleTh: 'A', cover: BookCoverModel.defaults());
      await notifier.createNotebook(titleTh: 'B', cover: BookCoverModel.defaults());
      await settle();
      final aId = notifier.state.notebooks.first.id;
      await notifier.addTag(aId, 'งาน');
      await notifier.toggleFavorite(aId);
      await settle();

      notifier.setActiveTag('งาน');
      await settle();
      expect(notifier.state.visibleNotebooks.map((n) => n.titleTh), ['A']);

      notifier.setActiveTag(null);
      notifier.toggleFavoritesOnly();
      await settle();
      expect(notifier.state.favoritesOnly, isTrue);
      expect(notifier.state.visibleNotebooks.map((n) => n.titleTh), ['A']);
    });

    test('renameNotebook and renameFolder', () async {
      await notifier.createFolder(nameTh: 'เก่า', color: 0xFFE07A5F, emojiIcon: '📁');
      await notifier.createNotebook(titleTh: 'เดิม', cover: BookCoverModel.defaults());
      await settle();

      final folderId = notifier.state.rootFolders.single.id;
      final notebookId = notifier.state.notebooks.single.id;

      await notifier.renameFolder(folderId, 'ใหม่');
      await notifier.renameNotebook(notebookId, 'เปลี่ยนแล้ว');
      await settle();

      expect(notifier.state.folderById(folderId)!.nameTh, 'ใหม่');
      expect(notifier.state.notebookById(notebookId)!.titleTh, 'เปลี่ยนแล้ว');
    });

    test('deleteNotebook removes pages and folder references', () async {
      await notifier.createFolder(nameTh: 'F', color: 0xFFE07A5F, emojiIcon: '📁');
      await settle();
      final folderId = notifier.state.rootFolders.single.id;
      await notifier.createNotebook(
        titleTh: 'N',
        cover: BookCoverModel.defaults(),
        folderId: folderId,
      );
      await settle();
      final notebook = notifier.state.notebooks.single;
      final pageId = notebook.pageIds.single;

      await notifier.deleteNotebook(notebook.id);
      await settle();

      expect(notifier.state.notebooks, isEmpty);
      expect(notifier.state.notebooksIn(folderId), isEmpty);
      expect(notifier.state.folderById(folderId)!.notebookIds, isEmpty);
      expect(HiveService.pageBox.get(pageId), isNull);
    });

    test('deleteFolder cascades through the subtree', () async {
      await notifier.createFolder(nameTh: 'Root', color: 0xFFE07A5F, emojiIcon: '📁');
      await settle();
      final rootId = notifier.state.rootFolders.single.id;

      await notifier.createFolder(
        nameTh: 'Sub',
        color: 0xFFF2CC8F,
        emojiIcon: '📔',
        parentId: rootId,
      );
      await settle();
      final subId = notifier.state.childrenOf(rootId).single.id;

      await notifier.createNotebook(
        titleTh: 'N1',
        cover: BookCoverModel.defaults(),
        folderId: rootId,
      );
      await notifier.createNotebook(
        titleTh: 'N2',
        cover: BookCoverModel.defaults(),
        folderId: subId,
      );
      await settle();
      final pageIds = notifier.state.notebooks.expand((n) => n.pageIds).toList();

      notifier.openFolder(subId);
      await settle();
      expect(notifier.state.currentFolderId, subId);

      await notifier.deleteFolder(rootId);
      await settle();

      expect(notifier.state.folders, isEmpty);
      expect(notifier.state.notebooks, isEmpty);
      // All pages in the subtree were deleted.
      for (final pageId in pageIds) {
        expect(HiveService.pageBox.get(pageId), isNull);
      }
      // Current folder was inside the deleted subtree -> back to root.
      expect(notifier.state.currentFolderId, isNull);
    });
  });

  // ---------------------------------------------------------------------------
  // Widget flow: create a notebook through the UI
  // ---------------------------------------------------------------------------
  // Hive's file-backed `put` uses real dart:io I/O that never completes inside
  // testWidgets' fake-async zone, so the widget test injects an in-memory fake
  // repository. Real persistence is covered by the repository/notifier tests
  // above (which run in real async).
  group('BookshelfScreen', () {
    testWidgets('empty state -> FAB -> create notebook -> grid shows it',
        (tester) async {
      final fakeRepo = _FakeBookshelfRepository();

      // ThaiJournalApp wires the Thai localization + theme delegates.
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            bookshelfRepositoryProvider.overrideWithValue(fakeRepo),
          ],
          child: const ThaiJournalApp(),
        ),
      );
      await tester.pumpAndSettle();

      // Empty bookshelf state (Thai l10n).
      expect(find.text('ยังไม่มีสมุดบันทึก'), findsOneWidget);

      // FAB -> create menu (no text field yet, pumpAndSettle is safe).
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(find.text('สร้างรายการใหม่'), findsOneWidget);

      // Choose "new notebook". The dialog autofocuses a TextField whose
      // blinking cursor never settles, so use explicit pumps while it's open.
      await tester.tap(find.widgetWithText(ListTile, 'สมุดใหม่'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.widgetWithText(FilledButton, 'สร้าง'), findsOneWidget);

      // Fill the title and create.
      await tester.enterText(find.byType(TextField), 'ไดอารี่วันแรก');
      await tester.pump();
      await tester.tap(find.widgetWithText(FilledButton, 'สร้าง'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350)); // dialog closes
      await tester.pumpAndSettle();

      // The notebook card renders the title twice: on the 3D cover and as
      // the card label below it.
      expect(find.text('ไดอารี่วันแรก'), findsNWidgets(2));
      // The fake repository received the notebook + its first blank page.
      expect(fakeRepo.notebooks, hasLength(1));
      expect(fakeRepo.pages, hasLength(1));
      expect(fakeRepo.notebooks.values.single.titleTh, 'ไดอารี่วันแรก');

      // Long-press the card -> actions sheet -> favorite.
      await tester.longPress(find.byType(NotebookCard));
      await tester.pumpAndSettle();
      await tester.tap(find.text('เพิ่มรายการโปรด'));
      await tester.pumpAndSettle();
      expect(fakeRepo.notebooks.values.single.isFavorite, isTrue);
    });
  });
}

/// In-memory [BookshelfRepository] for widget tests (real Hive file I/O does
/// not complete inside testWidgets' fake-async zone).
class _FakeBookshelfRepository implements BookshelfRepository {
  final Map<String, FolderModel> folders = <String, FolderModel>{};
  final Map<String, NotebookModel> notebooks = <String, NotebookModel>{};
  final Map<String, PageModel> pages = <String, PageModel>{};

  @override
  List<FolderModel> loadFolders() => folders.values.toList();

  @override
  List<NotebookModel> loadNotebooks() => notebooks.values.toList();

  @override
  Future<void> saveFolder(FolderModel folder) async => folders[folder.id] = folder;

  @override
  Future<void> deleteFolder(String id) async => folders.remove(id);

  @override
  Future<void> saveNotebook(NotebookModel notebook) async =>
      notebooks[notebook.id] = notebook;

  @override
  Future<void> deleteNotebook(String id) async => notebooks.remove(id);

  @override
  Future<void> savePage(PageModel page) async => pages[page.id] = page;

  @override
  Future<void> deletePage(String id) async => pages.remove(id);
}
