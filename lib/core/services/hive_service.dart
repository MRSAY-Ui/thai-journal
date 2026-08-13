// hive_flutter re-exports package:hive (Box, TypeAdapter, Hive, ...).
import 'package:hive_flutter/hive_flutter.dart';

import '../../data/models/app_settings_model.dart';
import '../../data/models/audio_entry_model.dart';
import '../../data/models/book_cover_model.dart';
import '../../data/models/folder_model.dart';
import '../../data/models/mood_entry_model.dart';
import '../../data/models/notebook_model.dart';
import '../../data/models/page_model.dart';
import '../../data/models/paper_template_model.dart';
import '../../data/models/sticker_instance_model.dart';
import '../../data/models/stroke_model.dart';
import '../../data/models/tab_session_model.dart';
import '../constants/app_constants.dart';

/// Hive bootstrap + box management (PLAN.md Section 1 - hive_service.dart).
///
/// On web, `Hive.initFlutter()` stores boxes in IndexedDB (PLAN.md Section 2:
/// "All providers persist via hive_service -> IndexedDB"). Every model's
/// TypeAdapter is registered here - see the registry comment below.
class HiveService {
  HiveService._();

  // ---------------------------------------------------------------------------
  // TypeID registry (PLAN.md Section 2 - No Conflicts)
  // ---------------------------------------------------------------------------
  //  1  PageModel                2  StrokeModel
  //  3  PaperTemplateModel       4  MoodEntryModel
  //  5  (reserved)               6  AppSettingsModel
  //  7  (reserved)               8  (reserved)
  //  9  (reserved)              10  FolderModel
  // 11  NotebookModel           12  BookCoverModel
  // 13  TabSessionModel         14  AudioEntryModel
  // 15  StickerInstanceModel
  // ---------------------------------------------------------------------------

  /// Initializes Hive (IndexedDB on web), registers every TypeAdapter and
  /// opens all application boxes. Called once from `main()` before `runApp`.
  static Future<void> init() async {
    await Hive.initFlutter();
    registerAdapters();
    await openBoxes();
  }

  /// Registers all adapters (TypeIDs 1-15). Idempotent - safe to call from
  /// tests as well.
  static void registerAdapters() {
    Hive.registerAdapter(PageModelAdapter()); // 1
    Hive.registerAdapter(StrokeModelAdapter()); // 2
    Hive.registerAdapter(PaperTemplateModelAdapter()); // 3
    Hive.registerAdapter(MoodEntryModelAdapter()); // 4
    Hive.registerAdapter(AppSettingsModelAdapter()); // 6
    Hive.registerAdapter(FolderModelAdapter()); // 10
    Hive.registerAdapter(NotebookModelAdapter()); // 11
    Hive.registerAdapter(BookCoverModelAdapter()); // 12
    Hive.registerAdapter(TabSessionModelAdapter()); // 13
    Hive.registerAdapter(AudioEntryModelAdapter()); // 14
    Hive.registerAdapter(StickerInstanceModelAdapter()); // 15
  }

  /// Opens every box used by the app. Box names live in [AppConstants].
  static Future<void> openBoxes() async {
    await Hive.openBox<FolderModel>(AppConstants.boxFolders);
    await Hive.openBox<NotebookModel>(AppConstants.boxNotebooks);
    await Hive.openBox<BookCoverModel>(AppConstants.boxCovers);
    await Hive.openBox<TabSessionModel>(AppConstants.boxTabSessions);
    await Hive.openBox<PageModel>(AppConstants.boxPages);
    await Hive.openBox<StrokeModel>(AppConstants.boxStrokes);
    await Hive.openBox<PaperTemplateModel>(AppConstants.boxPapers);
    await Hive.openBox<MoodEntryModel>(AppConstants.boxMoods);
    await Hive.openBox<AppSettingsModel>(AppConstants.boxSettings);
    await Hive.openBox<AudioEntryModel>(AppConstants.boxAudioEntries);
    await Hive.openBox<StickerInstanceModel>(AppConstants.boxStickers);
  }

  // ---------------------------------------------------------------------------
  // Box accessors
  // ---------------------------------------------------------------------------
  static Box<FolderModel> get folderBox => Hive.box<FolderModel>(AppConstants.boxFolders);
  static Box<NotebookModel> get notebookBox =>
      Hive.box<NotebookModel>(AppConstants.boxNotebooks);
  static Box<BookCoverModel> get coverBox => Hive.box<BookCoverModel>(AppConstants.boxCovers);
  static Box<TabSessionModel> get tabSessionBox =>
      Hive.box<TabSessionModel>(AppConstants.boxTabSessions);
  static Box<PageModel> get pageBox => Hive.box<PageModel>(AppConstants.boxPages);
  static Box<StrokeModel> get strokeBox => Hive.box<StrokeModel>(AppConstants.boxStrokes);
  static Box<PaperTemplateModel> get paperBox =>
      Hive.box<PaperTemplateModel>(AppConstants.boxPapers);
  static Box<MoodEntryModel> get moodBox => Hive.box<MoodEntryModel>(AppConstants.boxMoods);
  static Box<AppSettingsModel> get settingsBox =>
      Hive.box<AppSettingsModel>(AppConstants.boxSettings);
  static Box<AudioEntryModel> get audioEntryBox =>
      Hive.box<AudioEntryModel>(AppConstants.boxAudioEntries);
  static Box<StickerInstanceModel> get stickerBox =>
      Hive.box<StickerInstanceModel>(AppConstants.boxStickers);
}
