import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_th.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('th')];

  /// No description provided for @appTitle.
  ///
  /// In th, this message translates to:
  /// **'บันทึกใจ'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In th, this message translates to:
  /// **'สมุดบันทึกภาษาไทย'**
  String get appSubtitle;

  /// No description provided for @bookshelfTitle.
  ///
  /// In th, this message translates to:
  /// **'ชั้นหนังสือ'**
  String get bookshelfTitle;

  /// No description provided for @bookshelfEmpty.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่มีสมุดบันทึก'**
  String get bookshelfEmpty;

  /// No description provided for @bookshelfEmptyHint.
  ///
  /// In th, this message translates to:
  /// **'แตะ + เพื่อสร้างสมุดเล่มแรกของคุณ'**
  String get bookshelfEmptyHint;

  /// Number of notebooks shown on the bookshelf
  ///
  /// In th, this message translates to:
  /// **'มีสมุด {count} เล่ม'**
  String bookshelfCount(int count);

  /// No description provided for @newNotebook.
  ///
  /// In th, this message translates to:
  /// **'สมุดใหม่'**
  String get newNotebook;

  /// No description provided for @newFolder.
  ///
  /// In th, this message translates to:
  /// **'โฟลเดอร์ใหม่'**
  String get newFolder;

  /// No description provided for @folderName.
  ///
  /// In th, this message translates to:
  /// **'ชื่อโฟลเดอร์'**
  String get folderName;

  /// No description provided for @folderPlaceholder.
  ///
  /// In th, this message translates to:
  /// **'เช่น สมุดงาน, ไดอารี่ส่วนตัว'**
  String get folderPlaceholder;

  /// No description provided for @rename.
  ///
  /// In th, this message translates to:
  /// **'เปลี่ยนชื่อ'**
  String get rename;

  /// No description provided for @delete.
  ///
  /// In th, this message translates to:
  /// **'ลบ'**
  String get delete;

  /// No description provided for @cancel.
  ///
  /// In th, this message translates to:
  /// **'ยกเลิก'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In th, this message translates to:
  /// **'ยืนยัน'**
  String get confirm;

  /// No description provided for @save.
  ///
  /// In th, this message translates to:
  /// **'บันทึก'**
  String get save;

  /// No description provided for @close.
  ///
  /// In th, this message translates to:
  /// **'ปิด'**
  String get close;

  /// No description provided for @done.
  ///
  /// In th, this message translates to:
  /// **'เสร็จสิ้น'**
  String get done;

  /// No description provided for @edit.
  ///
  /// In th, this message translates to:
  /// **'แก้ไข'**
  String get edit;

  /// No description provided for @add.
  ///
  /// In th, this message translates to:
  /// **'เพิ่ม'**
  String get add;

  /// No description provided for @search.
  ///
  /// In th, this message translates to:
  /// **'ค้นหา'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In th, this message translates to:
  /// **'ค้นหาสมุดหรือโฟลเดอร์'**
  String get searchHint;

  /// No description provided for @favorites.
  ///
  /// In th, this message translates to:
  /// **'รายการโปรด'**
  String get favorites;

  /// No description provided for @tags.
  ///
  /// In th, this message translates to:
  /// **'แท็ก'**
  String get tags;

  /// No description provided for @allNotebooks.
  ///
  /// In th, this message translates to:
  /// **'สมุดทั้งหมด'**
  String get allNotebooks;

  /// No description provided for @sortByDate.
  ///
  /// In th, this message translates to:
  /// **'เรียงตามวันที่'**
  String get sortByDate;

  /// No description provided for @sortByTitle.
  ///
  /// In th, this message translates to:
  /// **'เรียงตามชื่อ'**
  String get sortByTitle;

  /// No description provided for @folderEmpty.
  ///
  /// In th, this message translates to:
  /// **'โฟลเดอร์ว่างเปล่า'**
  String get folderEmpty;

  /// No description provided for @deleteConfirmTitle.
  ///
  /// In th, this message translates to:
  /// **'ยืนยันการลบ'**
  String get deleteConfirmTitle;

  /// No description provided for @deleteNotebookMessage.
  ///
  /// In th, this message translates to:
  /// **'ลบสมุดนี้และหน้าทั้งหมด? การกระทำนี้ไม่สามารถย้อนกลับได้'**
  String get deleteNotebookMessage;

  /// No description provided for @deleteFolderMessage.
  ///
  /// In th, this message translates to:
  /// **'ลบโฟลเดอร์นี้และเนื้อหาทั้งหมด?'**
  String get deleteFolderMessage;

  /// No description provided for @yes.
  ///
  /// In th, this message translates to:
  /// **'ใช่'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In th, this message translates to:
  /// **'ไม่'**
  String get no;

  /// No description provided for @toolbar.
  ///
  /// In th, this message translates to:
  /// **'แถบเครื่องมือ'**
  String get toolbar;

  /// No description provided for @pen.
  ///
  /// In th, this message translates to:
  /// **'ปากกา'**
  String get pen;

  /// No description provided for @ballpoint.
  ///
  /// In th, this message translates to:
  /// **'ปากกาลูกลื่น'**
  String get ballpoint;

  /// No description provided for @fountain.
  ///
  /// In th, this message translates to:
  /// **'ปากกาหมึกซึม'**
  String get fountain;

  /// No description provided for @brushCalligraphy.
  ///
  /// In th, this message translates to:
  /// **'พู่กันคัดลายมือ'**
  String get brushCalligraphy;

  /// No description provided for @neonGlow.
  ///
  /// In th, this message translates to:
  /// **'นีออนเรืองแสง'**
  String get neonGlow;

  /// No description provided for @pencil.
  ///
  /// In th, this message translates to:
  /// **'ดินสอ'**
  String get pencil;

  /// No description provided for @highlighter.
  ///
  /// In th, this message translates to:
  /// **'ปากกาเน้นข้อความ'**
  String get highlighter;

  /// No description provided for @eraser.
  ///
  /// In th, this message translates to:
  /// **'ยางลบ'**
  String get eraser;

  /// No description provided for @lasso.
  ///
  /// In th, this message translates to:
  /// **'เลือกด้วยเส้นรอบ'**
  String get lasso;

  /// No description provided for @undo.
  ///
  /// In th, this message translates to:
  /// **'เลิกทำ'**
  String get undo;

  /// No description provided for @redo.
  ///
  /// In th, this message translates to:
  /// **'ทำซ้ำ'**
  String get redo;

  /// No description provided for @colorPicker.
  ///
  /// In th, this message translates to:
  /// **'เลือกสี'**
  String get colorPicker;

  /// No description provided for @thickness.
  ///
  /// In th, this message translates to:
  /// **'ความหนา'**
  String get thickness;

  /// No description provided for @preset1.
  ///
  /// In th, this message translates to:
  /// **'สีตั้งค่า 1'**
  String get preset1;

  /// No description provided for @preset2.
  ///
  /// In th, this message translates to:
  /// **'สีตั้งค่า 2'**
  String get preset2;

  /// No description provided for @preset3.
  ///
  /// In th, this message translates to:
  /// **'สีตั้งค่า 3'**
  String get preset3;

  /// No description provided for @preset4.
  ///
  /// In th, this message translates to:
  /// **'สีตั้งค่า 4'**
  String get preset4;

  /// No description provided for @paperBlank.
  ///
  /// In th, this message translates to:
  /// **'กระดาษเปล่า'**
  String get paperBlank;

  /// No description provided for @paperLined.
  ///
  /// In th, this message translates to:
  /// **'เส้นบรรทัด'**
  String get paperLined;

  /// No description provided for @paperLinedWide.
  ///
  /// In th, this message translates to:
  /// **'เส้นบรรทัดกว้าง'**
  String get paperLinedWide;

  /// No description provided for @paperGrid.
  ///
  /// In th, this message translates to:
  /// **'ตาราง'**
  String get paperGrid;

  /// No description provided for @paperGridSmall.
  ///
  /// In th, this message translates to:
  /// **'ตารางเล็ก'**
  String get paperGridSmall;

  /// No description provided for @paperDot.
  ///
  /// In th, this message translates to:
  /// **'จุด'**
  String get paperDot;

  /// No description provided for @paperEyeCare.
  ///
  /// In th, this message translates to:
  /// **'ถนอมสายตา'**
  String get paperEyeCare;

  /// No description provided for @paperDark.
  ///
  /// In th, this message translates to:
  /// **'พื้นหลังเข้ม'**
  String get paperDark;

  /// No description provided for @paperCornell.
  ///
  /// In th, this message translates to:
  /// **'คอร์เนลล์'**
  String get paperCornell;

  /// No description provided for @paperMusic.
  ///
  /// In th, this message translates to:
  /// **'โน้ตดนตรี'**
  String get paperMusic;

  /// No description provided for @paperEngineering.
  ///
  /// In th, this message translates to:
  /// **'วิศวกรรม'**
  String get paperEngineering;

  /// No description provided for @paperVocab.
  ///
  /// In th, this message translates to:
  /// **'ศัพท์'**
  String get paperVocab;

  /// No description provided for @paperPlanner.
  ///
  /// In th, this message translates to:
  /// **'วางแผน'**
  String get paperPlanner;

  /// No description provided for @paperPlannerWeekly.
  ///
  /// In th, this message translates to:
  /// **'วางแผนรายสัปดาห์'**
  String get paperPlannerWeekly;

  /// No description provided for @paperDecorative.
  ///
  /// In th, this message translates to:
  /// **'ตกแต่ง'**
  String get paperDecorative;

  /// No description provided for @moodTitle.
  ///
  /// In th, this message translates to:
  /// **'บันทึกอารมณ์'**
  String get moodTitle;

  /// No description provided for @moodHappy.
  ///
  /// In th, this message translates to:
  /// **'มีความสุข'**
  String get moodHappy;

  /// No description provided for @moodCalm.
  ///
  /// In th, this message translates to:
  /// **'สงบ'**
  String get moodCalm;

  /// No description provided for @moodExcited.
  ///
  /// In th, this message translates to:
  /// **'ตื่นเต้น'**
  String get moodExcited;

  /// No description provided for @moodAnxious.
  ///
  /// In th, this message translates to:
  /// **'กังวล'**
  String get moodAnxious;

  /// No description provided for @moodSad.
  ///
  /// In th, this message translates to:
  /// **'เศร้า'**
  String get moodSad;

  /// No description provided for @moodCrying.
  ///
  /// In th, this message translates to:
  /// **'ร้องไห้'**
  String get moodCrying;

  /// No description provided for @moodAngry.
  ///
  /// In th, this message translates to:
  /// **'โกรธ'**
  String get moodAngry;

  /// No description provided for @moodTired.
  ///
  /// In th, this message translates to:
  /// **'เหนื่อย'**
  String get moodTired;

  /// No description provided for @moodLoved.
  ///
  /// In th, this message translates to:
  /// **'อบอุ่นหัวใจ'**
  String get moodLoved;

  /// No description provided for @moodFocused.
  ///
  /// In th, this message translates to:
  /// **'ตั้งใจ'**
  String get moodFocused;

  /// No description provided for @moodNoteHint.
  ///
  /// In th, this message translates to:
  /// **'เล่าเรื่องราวของคุณ...'**
  String get moodNoteHint;

  /// No description provided for @settingsTitle.
  ///
  /// In th, this message translates to:
  /// **'ตั้งค่า'**
  String get settingsTitle;

  /// No description provided for @settingsAppearance.
  ///
  /// In th, this message translates to:
  /// **'รูปลักษณ์'**
  String get settingsAppearance;

  /// No description provided for @theme.
  ///
  /// In th, this message translates to:
  /// **'ธีม'**
  String get theme;

  /// No description provided for @themeWarm.
  ///
  /// In th, this message translates to:
  /// **'อบอุ่น'**
  String get themeWarm;

  /// No description provided for @themeLight.
  ///
  /// In th, this message translates to:
  /// **'สว่าง'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In th, this message translates to:
  /// **'มืด'**
  String get themeDark;

  /// No description provided for @fontFamily.
  ///
  /// In th, this message translates to:
  /// **'แบบตัวอักษร'**
  String get fontFamily;

  /// No description provided for @fontSarabun.
  ///
  /// In th, this message translates to:
  /// **'สรบุญ'**
  String get fontSarabun;

  /// No description provided for @fontMali.
  ///
  /// In th, this message translates to:
  /// **'มลิ'**
  String get fontMali;

  /// No description provided for @fontItim.
  ///
  /// In th, this message translates to:
  /// **'อิติม'**
  String get fontItim;

  /// No description provided for @fontCharm.
  ///
  /// In th, this message translates to:
  /// **'ชาร์ม'**
  String get fontCharm;

  /// No description provided for @defaultPen.
  ///
  /// In th, this message translates to:
  /// **'ปากกาเริ่มต้น'**
  String get defaultPen;

  /// No description provided for @haptics.
  ///
  /// In th, this message translates to:
  /// **'สั่นเมื่อสัมผัส'**
  String get haptics;

  /// No description provided for @language.
  ///
  /// In th, this message translates to:
  /// **'ภาษา'**
  String get language;

  /// No description provided for @buddhistEra.
  ///
  /// In th, this message translates to:
  /// **'ใช้ปี พ.ศ.'**
  String get buddhistEra;

  /// No description provided for @about.
  ///
  /// In th, this message translates to:
  /// **'เกี่ยวกับ'**
  String get about;

  /// No description provided for @version.
  ///
  /// In th, this message translates to:
  /// **'เวอร์ชัน'**
  String get version;

  /// No description provided for @bookCoverTitle.
  ///
  /// In th, this message translates to:
  /// **'ปกสมุด'**
  String get bookCoverTitle;

  /// No description provided for @coverTexture.
  ///
  /// In th, this message translates to:
  /// **'พื้นผิวปก'**
  String get coverTexture;

  /// No description provided for @coverBaseColor.
  ///
  /// In th, this message translates to:
  /// **'สีพื้น'**
  String get coverBaseColor;

  /// No description provided for @coverTitleFont.
  ///
  /// In th, this message translates to:
  /// **'แบบตัวอักษรชื่อเรื่อง'**
  String get coverTitleFont;

  /// No description provided for @coverBanner.
  ///
  /// In th, this message translates to:
  /// **'แถบปก'**
  String get coverBanner;

  /// No description provided for @textureKraft.
  ///
  /// In th, this message translates to:
  /// **'กระดาษคราฟท์'**
  String get textureKraft;

  /// No description provided for @textureLinen.
  ///
  /// In th, this message translates to:
  /// **'ผ้าลินิน'**
  String get textureLinen;

  /// No description provided for @textureBlackboard.
  ///
  /// In th, this message translates to:
  /// **'กระดานดำ'**
  String get textureBlackboard;

  /// No description provided for @textureNone.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีพื้นผิว'**
  String get textureNone;

  /// No description provided for @notebookTitle.
  ///
  /// In th, this message translates to:
  /// **'ชื่อสมุด'**
  String get notebookTitle;

  /// No description provided for @notebookTitleHint.
  ///
  /// In th, this message translates to:
  /// **'เช่น ไดอารี่, สมุดวาดรูป, บันทึกการอ่าน'**
  String get notebookTitleHint;

  /// No description provided for @create.
  ///
  /// In th, this message translates to:
  /// **'สร้าง'**
  String get create;

  /// No description provided for @editCover.
  ///
  /// In th, this message translates to:
  /// **'แก้ไขปก'**
  String get editCover;

  /// No description provided for @coverColor.
  ///
  /// In th, this message translates to:
  /// **'สีปก'**
  String get coverColor;

  /// No description provided for @bannerNone.
  ///
  /// In th, this message translates to:
  /// **'ไม่มีแถบ'**
  String get bannerNone;

  /// No description provided for @bannerTop.
  ///
  /// In th, this message translates to:
  /// **'แถบบน'**
  String get bannerTop;

  /// No description provided for @bannerBottom.
  ///
  /// In th, this message translates to:
  /// **'แถบล่าง'**
  String get bannerBottom;

  /// No description provided for @bannerCenter.
  ///
  /// In th, this message translates to:
  /// **'แถบกลาง'**
  String get bannerCenter;

  /// No description provided for @allItems.
  ///
  /// In th, this message translates to:
  /// **'ทั้งหมด'**
  String get allItems;

  /// No description provided for @addToFavorites.
  ///
  /// In th, this message translates to:
  /// **'เพิ่มรายการโปรด'**
  String get addToFavorites;

  /// No description provided for @removeFromFavorites.
  ///
  /// In th, this message translates to:
  /// **'นำออกจากรายการโปรด'**
  String get removeFromFavorites;

  /// No description provided for @addTag.
  ///
  /// In th, this message translates to:
  /// **'เพิ่มแท็ก'**
  String get addTag;

  /// No description provided for @tagName.
  ///
  /// In th, this message translates to:
  /// **'ชื่อแท็ก'**
  String get tagName;

  /// No description provided for @tagPlaceholder.
  ///
  /// In th, this message translates to:
  /// **'เช่น งาน, เที่ยว, ไดอารี่'**
  String get tagPlaceholder;

  /// No description provided for @noSearchResults.
  ///
  /// In th, this message translates to:
  /// **'ไม่พบผลการค้นหา'**
  String get noSearchResults;

  /// No description provided for @createMenu.
  ///
  /// In th, this message translates to:
  /// **'สร้างรายการใหม่'**
  String get createMenu;

  /// No description provided for @openNotebookHint.
  ///
  /// In th, this message translates to:
  /// **'โหมดหนังสือ (พลิกหน้า) จะมาในเฟสถัดไป'**
  String get openNotebookHint;

  /// Item count badge shown on folder cards
  ///
  /// In th, this message translates to:
  /// **'มี {count} รายการ'**
  String itemsInFolder(int count);

  /// No description provided for @toolHand.
  ///
  /// In th, this message translates to:
  /// **'มือ'**
  String get toolHand;

  /// No description provided for @toolFill.
  ///
  /// In th, this message translates to:
  /// **'ถมสี'**
  String get toolFill;

  /// No description provided for @clearPage.
  ///
  /// In th, this message translates to:
  /// **'ล้างหน้ากระดาษ'**
  String get clearPage;

  /// No description provided for @clearPageConfirm.
  ///
  /// In th, this message translates to:
  /// **'ลบเส้นและสติกเกอร์ทั้งหมดบนหน้านี้?'**
  String get clearPageConfirm;

  /// No description provided for @newPage.
  ///
  /// In th, this message translates to:
  /// **'หน้าใหม่'**
  String get newPage;

  /// Current page indicator in book mode
  ///
  /// In th, this message translates to:
  /// **'หน้า {current} / {total}'**
  String pageCount(int current, int total);

  /// No description provided for @bookMode.
  ///
  /// In th, this message translates to:
  /// **'โหมดหนังสือ'**
  String get bookMode;

  /// No description provided for @bookModeHint.
  ///
  /// In th, this message translates to:
  /// **'พลิกหน้ากระดาษเหมือนหนังสือจริง'**
  String get bookModeHint;

  /// No description provided for @canvasMode.
  ///
  /// In th, this message translates to:
  /// **'โหมดหน้ากระดาษ'**
  String get canvasMode;

  /// No description provided for @paperTemplate.
  ///
  /// In th, this message translates to:
  /// **'แบบกระดาษ'**
  String get paperTemplate;

  /// No description provided for @addSticker.
  ///
  /// In th, this message translates to:
  /// **'เพิ่มสติกเกอร์'**
  String get addSticker;

  /// No description provided for @stickerPacks.
  ///
  /// In th, this message translates to:
  /// **'ชุดสติกเกอร์'**
  String get stickerPacks;

  /// No description provided for @stickerEmoji.
  ///
  /// In th, this message translates to:
  /// **'อิโมจิ'**
  String get stickerEmoji;

  /// No description provided for @stickerWashi.
  ///
  /// In th, this message translates to:
  /// **'เทปวาชิ'**
  String get stickerWashi;

  /// No description provided for @stickerFrame.
  ///
  /// In th, this message translates to:
  /// **'กรอบตกแต่ง'**
  String get stickerFrame;

  /// No description provided for @tabNew.
  ///
  /// In th, this message translates to:
  /// **'แท็บใหม่'**
  String get tabNew;

  /// No description provided for @closeTab.
  ///
  /// In th, this message translates to:
  /// **'ปิดแท็บ'**
  String get closeTab;

  /// No description provided for @workspaceTitle.
  ///
  /// In th, this message translates to:
  /// **'พื้นที่ทำงาน'**
  String get workspaceTitle;

  /// No description provided for @snapHint.
  ///
  /// In th, this message translates to:
  /// **'กดค้าง 500 มิลลิวินาทีเพื่อวาดรูปทรงสมบูรณ์'**
  String get snapHint;

  /// No description provided for @selectionHint.
  ///
  /// In th, this message translates to:
  /// **'ลากเส้นรอบเพื่อเลือก ลากเพื่อย้าย'**
  String get selectionHint;

  /// Number of strokes selected by the lasso
  ///
  /// In th, this message translates to:
  /// **'เลือก {count} เส้น'**
  String selectionCount(int count);

  /// No description provided for @deleteSelection.
  ///
  /// In th, this message translates to:
  /// **'ลบเส้นที่เลือก'**
  String get deleteSelection;

  /// No description provided for @duplicateSelection.
  ///
  /// In th, this message translates to:
  /// **'ทำสำเนา'**
  String get duplicateSelection;

  /// No description provided for @resizeSelection.
  ///
  /// In th, this message translates to:
  /// **'ย่อ/ขยาย'**
  String get resizeSelection;

  /// No description provided for @recolorSelection.
  ///
  /// In th, this message translates to:
  /// **'เปลี่ยนสี'**
  String get recolorSelection;

  /// No description provided for @audioSyncTitle.
  ///
  /// In th, this message translates to:
  /// **'เสียงพากย์'**
  String get audioSyncTitle;

  /// No description provided for @audioSyncHint.
  ///
  /// In th, this message translates to:
  /// **'บันทึกเสียงพร้อมวาดรูปเพื่อเล่นเส้นย้อนหลัง'**
  String get audioSyncHint;

  /// No description provided for @recordAudio.
  ///
  /// In th, this message translates to:
  /// **'เริ่มบันทึก'**
  String get recordAudio;

  /// No description provided for @stopRecording.
  ///
  /// In th, this message translates to:
  /// **'หยุดบันทึก'**
  String get stopRecording;

  /// No description provided for @playAudio.
  ///
  /// In th, this message translates to:
  /// **'เล่นเสียง'**
  String get playAudio;

  /// No description provided for @pauseAudio.
  ///
  /// In th, this message translates to:
  /// **'หยุดชั่วคราว'**
  String get pauseAudio;

  /// No description provided for @replayAudio.
  ///
  /// In th, this message translates to:
  /// **'เล่นซ้ำ'**
  String get replayAudio;

  /// No description provided for @recordingBadge.
  ///
  /// In th, this message translates to:
  /// **'กำลังบันทึก'**
  String get recordingBadge;

  /// No description provided for @noAudioEntry.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่มีเสียงพากย์ในหน้านี้'**
  String get noAudioEntry;

  /// No description provided for @audioUnsupported.
  ///
  /// In th, this message translates to:
  /// **'เบราว์เซอร์นี้ไม่รองรับการบันทึกเสียง'**
  String get audioUnsupported;

  /// No description provided for @backupTitle.
  ///
  /// In th, this message translates to:
  /// **'สำรองข้อมูล'**
  String get backupTitle;

  /// No description provided for @backupHint.
  ///
  /// In th, this message translates to:
  /// **'ส่งออกไฟล์ .zip ของสมุด หน้า และเส้นทั้งหมด'**
  String get backupHint;

  /// No description provided for @exportBackup.
  ///
  /// In th, this message translates to:
  /// **'ส่งออกข้อมูลสำรอง'**
  String get exportBackup;

  /// No description provided for @importBackup.
  ///
  /// In th, this message translates to:
  /// **'นำเข้าข้อมูลสำรอง'**
  String get importBackup;

  /// No description provided for @backupSuccess.
  ///
  /// In th, this message translates to:
  /// **'ส่งออกข้อมูลสำเร็จ'**
  String get backupSuccess;

  /// No description provided for @backupFailed.
  ///
  /// In th, this message translates to:
  /// **'ส่งออกข้อมูลไม่สำเร็จ'**
  String get backupFailed;

  /// No description provided for @restoreSuccess.
  ///
  /// In th, this message translates to:
  /// **'นำเข้าข้อมูลสำเร็จ'**
  String get restoreSuccess;

  /// No description provided for @restoreFailed.
  ///
  /// In th, this message translates to:
  /// **'นำเข้าข้อมูลไม่สำเร็จ'**
  String get restoreFailed;

  /// No description provided for @moodToday.
  ///
  /// In th, this message translates to:
  /// **'อารมณ์วันนี้'**
  String get moodToday;

  /// No description provided for @moodHistory.
  ///
  /// In th, this message translates to:
  /// **'ประวัติอารมณ์'**
  String get moodHistory;

  /// No description provided for @moodSaved.
  ///
  /// In th, this message translates to:
  /// **'บันทึกอารมณ์แล้ว'**
  String get moodSaved;

  /// No description provided for @moodNote.
  ///
  /// In th, this message translates to:
  /// **'บันทึกเรื่องราว'**
  String get moodNote;

  /// No description provided for @moodDelete.
  ///
  /// In th, this message translates to:
  /// **'ลบบันทึกวันนี้'**
  String get moodDelete;

  /// No description provided for @moodEmpty.
  ///
  /// In th, this message translates to:
  /// **'ยังไม่มีบันทึกอารมณ์'**
  String get moodEmpty;

  /// No description provided for @dataStorage.
  ///
  /// In th, this message translates to:
  /// **'การจัดเก็บข้อมูล'**
  String get dataStorage;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['th'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'th':
      return AppLocalizationsTh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
