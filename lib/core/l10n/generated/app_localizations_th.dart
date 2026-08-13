// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Thai (`th`).
class AppLocalizationsTh extends AppLocalizations {
  AppLocalizationsTh([String locale = 'th']) : super(locale);

  @override
  String get appTitle => 'บันทึกใจ';

  @override
  String get appSubtitle => 'สมุดบันทึกภาษาไทย';

  @override
  String get bookshelfTitle => 'ชั้นหนังสือ';

  @override
  String get bookshelfEmpty => 'ยังไม่มีสมุดบันทึก';

  @override
  String get bookshelfEmptyHint => 'แตะ + เพื่อสร้างสมุดเล่มแรกของคุณ';

  @override
  String bookshelfCount(int count) {
    return 'มีสมุด $count เล่ม';
  }

  @override
  String get newNotebook => 'สมุดใหม่';

  @override
  String get newFolder => 'โฟลเดอร์ใหม่';

  @override
  String get folderName => 'ชื่อโฟลเดอร์';

  @override
  String get folderPlaceholder => 'เช่น สมุดงาน, ไดอารี่ส่วนตัว';

  @override
  String get rename => 'เปลี่ยนชื่อ';

  @override
  String get delete => 'ลบ';

  @override
  String get cancel => 'ยกเลิก';

  @override
  String get confirm => 'ยืนยัน';

  @override
  String get save => 'บันทึก';

  @override
  String get close => 'ปิด';

  @override
  String get done => 'เสร็จสิ้น';

  @override
  String get edit => 'แก้ไข';

  @override
  String get add => 'เพิ่ม';

  @override
  String get search => 'ค้นหา';

  @override
  String get searchHint => 'ค้นหาสมุดหรือโฟลเดอร์';

  @override
  String get favorites => 'รายการโปรด';

  @override
  String get tags => 'แท็ก';

  @override
  String get allNotebooks => 'สมุดทั้งหมด';

  @override
  String get sortByDate => 'เรียงตามวันที่';

  @override
  String get sortByTitle => 'เรียงตามชื่อ';

  @override
  String get folderEmpty => 'โฟลเดอร์ว่างเปล่า';

  @override
  String get deleteConfirmTitle => 'ยืนยันการลบ';

  @override
  String get deleteNotebookMessage =>
      'ลบสมุดนี้และหน้าทั้งหมด? การกระทำนี้ไม่สามารถย้อนกลับได้';

  @override
  String get deleteFolderMessage => 'ลบโฟลเดอร์นี้และเนื้อหาทั้งหมด?';

  @override
  String get yes => 'ใช่';

  @override
  String get no => 'ไม่';

  @override
  String get toolbar => 'แถบเครื่องมือ';

  @override
  String get pen => 'ปากกา';

  @override
  String get ballpoint => 'ปากกาลูกลื่น';

  @override
  String get fountain => 'ปากกาหมึกซึม';

  @override
  String get brushCalligraphy => 'พู่กันคัดลายมือ';

  @override
  String get neonGlow => 'นีออนเรืองแสง';

  @override
  String get pencil => 'ดินสอ';

  @override
  String get highlighter => 'ปากกาเน้นข้อความ';

  @override
  String get eraser => 'ยางลบ';

  @override
  String get lasso => 'เลือกด้วยเส้นรอบ';

  @override
  String get undo => 'เลิกทำ';

  @override
  String get redo => 'ทำซ้ำ';

  @override
  String get colorPicker => 'เลือกสี';

  @override
  String get thickness => 'ความหนา';

  @override
  String get preset1 => 'สีตั้งค่า 1';

  @override
  String get preset2 => 'สีตั้งค่า 2';

  @override
  String get preset3 => 'สีตั้งค่า 3';

  @override
  String get preset4 => 'สีตั้งค่า 4';

  @override
  String get paperBlank => 'กระดาษเปล่า';

  @override
  String get paperLined => 'เส้นบรรทัด';

  @override
  String get paperLinedWide => 'เส้นบรรทัดกว้าง';

  @override
  String get paperGrid => 'ตาราง';

  @override
  String get paperGridSmall => 'ตารางเล็ก';

  @override
  String get paperDot => 'จุด';

  @override
  String get paperEyeCare => 'ถนอมสายตา';

  @override
  String get paperDark => 'พื้นหลังเข้ม';

  @override
  String get paperCornell => 'คอร์เนลล์';

  @override
  String get paperMusic => 'โน้ตดนตรี';

  @override
  String get paperEngineering => 'วิศวกรรม';

  @override
  String get paperVocab => 'ศัพท์';

  @override
  String get paperPlanner => 'วางแผน';

  @override
  String get paperPlannerWeekly => 'วางแผนรายสัปดาห์';

  @override
  String get paperDecorative => 'ตกแต่ง';

  @override
  String get moodTitle => 'บันทึกอารมณ์';

  @override
  String get moodHappy => 'มีความสุข';

  @override
  String get moodCalm => 'สงบ';

  @override
  String get moodExcited => 'ตื่นเต้น';

  @override
  String get moodAnxious => 'กังวล';

  @override
  String get moodSad => 'เศร้า';

  @override
  String get moodCrying => 'ร้องไห้';

  @override
  String get moodAngry => 'โกรธ';

  @override
  String get moodTired => 'เหนื่อย';

  @override
  String get moodLoved => 'อบอุ่นหัวใจ';

  @override
  String get moodFocused => 'ตั้งใจ';

  @override
  String get moodNoteHint => 'เล่าเรื่องราวของคุณ...';

  @override
  String get settingsTitle => 'ตั้งค่า';

  @override
  String get settingsAppearance => 'รูปลักษณ์';

  @override
  String get theme => 'ธีม';

  @override
  String get themeWarm => 'อบอุ่น';

  @override
  String get themeLight => 'สว่าง';

  @override
  String get themeDark => 'มืด';

  @override
  String get fontFamily => 'แบบตัวอักษร';

  @override
  String get fontSarabun => 'สรบุญ';

  @override
  String get fontMali => 'มลิ';

  @override
  String get fontItim => 'อิติม';

  @override
  String get fontCharm => 'ชาร์ม';

  @override
  String get defaultPen => 'ปากกาเริ่มต้น';

  @override
  String get haptics => 'สั่นเมื่อสัมผัส';

  @override
  String get language => 'ภาษา';

  @override
  String get buddhistEra => 'ใช้ปี พ.ศ.';

  @override
  String get about => 'เกี่ยวกับ';

  @override
  String get version => 'เวอร์ชัน';

  @override
  String get bookCoverTitle => 'ปกสมุด';

  @override
  String get coverTexture => 'พื้นผิวปก';

  @override
  String get coverBaseColor => 'สีพื้น';

  @override
  String get coverTitleFont => 'แบบตัวอักษรชื่อเรื่อง';

  @override
  String get coverBanner => 'แถบปก';

  @override
  String get textureKraft => 'กระดาษคราฟท์';

  @override
  String get textureLinen => 'ผ้าลินิน';

  @override
  String get textureBlackboard => 'กระดานดำ';

  @override
  String get textureNone => 'ไม่มีพื้นผิว';

  @override
  String get notebookTitle => 'ชื่อสมุด';

  @override
  String get notebookTitleHint => 'เช่น ไดอารี่, สมุดวาดรูป, บันทึกการอ่าน';

  @override
  String get create => 'สร้าง';

  @override
  String get editCover => 'แก้ไขปก';

  @override
  String get coverColor => 'สีปก';

  @override
  String get bannerNone => 'ไม่มีแถบ';

  @override
  String get bannerTop => 'แถบบน';

  @override
  String get bannerBottom => 'แถบล่าง';

  @override
  String get bannerCenter => 'แถบกลาง';

  @override
  String get allItems => 'ทั้งหมด';

  @override
  String get addToFavorites => 'เพิ่มรายการโปรด';

  @override
  String get removeFromFavorites => 'นำออกจากรายการโปรด';

  @override
  String get addTag => 'เพิ่มแท็ก';

  @override
  String get tagName => 'ชื่อแท็ก';

  @override
  String get tagPlaceholder => 'เช่น งาน, เที่ยว, ไดอารี่';

  @override
  String get noSearchResults => 'ไม่พบผลการค้นหา';

  @override
  String get createMenu => 'สร้างรายการใหม่';

  @override
  String get openNotebookHint => 'โหมดหนังสือ (พลิกหน้า) จะมาในเฟสถัดไป';

  @override
  String itemsInFolder(int count) {
    return 'มี $count รายการ';
  }

  @override
  String get toolHand => 'มือ';

  @override
  String get toolFill => 'ถมสี';

  @override
  String get clearPage => 'ล้างหน้ากระดาษ';

  @override
  String get clearPageConfirm => 'ลบเส้นและสติกเกอร์ทั้งหมดบนหน้านี้?';

  @override
  String get newPage => 'หน้าใหม่';

  @override
  String pageCount(int current, int total) {
    return 'หน้า $current / $total';
  }

  @override
  String get bookMode => 'โหมดหนังสือ';

  @override
  String get bookModeHint => 'พลิกหน้ากระดาษเหมือนหนังสือจริง';

  @override
  String get canvasMode => 'โหมดหน้ากระดาษ';

  @override
  String get paperTemplate => 'แบบกระดาษ';

  @override
  String get addSticker => 'เพิ่มสติกเกอร์';

  @override
  String get stickerPacks => 'ชุดสติกเกอร์';

  @override
  String get stickerEmoji => 'อิโมจิ';

  @override
  String get stickerWashi => 'เทปวาชิ';

  @override
  String get stickerFrame => 'กรอบตกแต่ง';

  @override
  String get tabNew => 'แท็บใหม่';

  @override
  String get closeTab => 'ปิดแท็บ';

  @override
  String get workspaceTitle => 'พื้นที่ทำงาน';

  @override
  String get snapHint => 'กดค้าง 500 มิลลิวินาทีเพื่อวาดรูปทรงสมบูรณ์';

  @override
  String get selectionHint => 'ลากเส้นรอบเพื่อเลือก ลากเพื่อย้าย';

  @override
  String selectionCount(int count) {
    return 'เลือก $count เส้น';
  }

  @override
  String get deleteSelection => 'ลบเส้นที่เลือก';

  @override
  String get duplicateSelection => 'ทำสำเนา';

  @override
  String get resizeSelection => 'ย่อ/ขยาย';

  @override
  String get recolorSelection => 'เปลี่ยนสี';

  @override
  String get audioSyncTitle => 'เสียงพากย์';

  @override
  String get audioSyncHint => 'บันทึกเสียงพร้อมวาดรูปเพื่อเล่นเส้นย้อนหลัง';

  @override
  String get recordAudio => 'เริ่มบันทึก';

  @override
  String get stopRecording => 'หยุดบันทึก';

  @override
  String get playAudio => 'เล่นเสียง';

  @override
  String get pauseAudio => 'หยุดชั่วคราว';

  @override
  String get replayAudio => 'เล่นซ้ำ';

  @override
  String get recordingBadge => 'กำลังบันทึก';

  @override
  String get noAudioEntry => 'ยังไม่มีเสียงพากย์ในหน้านี้';

  @override
  String get audioUnsupported => 'เบราว์เซอร์นี้ไม่รองรับการบันทึกเสียง';

  @override
  String get backupTitle => 'สำรองข้อมูล';

  @override
  String get backupHint => 'ส่งออกไฟล์ .zip ของสมุด หน้า และเส้นทั้งหมด';

  @override
  String get exportBackup => 'ส่งออกข้อมูลสำรอง';

  @override
  String get importBackup => 'นำเข้าข้อมูลสำรอง';

  @override
  String get backupSuccess => 'ส่งออกข้อมูลสำเร็จ';

  @override
  String get backupFailed => 'ส่งออกข้อมูลไม่สำเร็จ';

  @override
  String get restoreSuccess => 'นำเข้าข้อมูลสำเร็จ';

  @override
  String get restoreFailed => 'นำเข้าข้อมูลไม่สำเร็จ';

  @override
  String get moodToday => 'อารมณ์วันนี้';

  @override
  String get moodHistory => 'ประวัติอารมณ์';

  @override
  String get moodSaved => 'บันทึกอารมณ์แล้ว';

  @override
  String get moodNote => 'บันทึกเรื่องราว';

  @override
  String get moodDelete => 'ลบบันทึกวันนี้';

  @override
  String get moodEmpty => 'ยังไม่มีบันทึกอารมณ์';

  @override
  String get dataStorage => 'การจัดเก็บข้อมูล';
}
