import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import 'web_bridge.dart';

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
import 'hive_service.dart';

/// One-tap data backup & restore (PLAN.md Sections 1 & 7 - backup_service.dart).
///
/// Exports every Hive box (IndexedDB on web) as a single `data.json` document
/// - audio blobs are embedded base64 - wrapped in a zip, and restores it back
/// via the iOS Files app picker. Works entirely offline.
class BackupService {
  BackupService._();

  static const String _documentName = 'data.json';
  static const String _fileName = 'บันทึกใจ-backup.zip';
  static const int _version = 1;

  // ---------------------------------------------------------------------------
  // Export
  // ---------------------------------------------------------------------------

  /// Collects every box into one JSON document.
  static Future<Map<String, dynamic>> collectAll() async {
    return <String, dynamic>{
      'version': _version,
      'exportedAt': DateTime.now().toIso8601String(),
      'boxes': <String, dynamic>{
        'folders': HiveService.folderBox.values.map((e) => e.toJson()).toList(),
        'notebooks': HiveService.notebookBox.values.map((e) => e.toJson()).toList(),
        'covers': HiveService.coverBox.values.map((e) => e.toJson()).toList(),
        'tabSessions': HiveService.tabSessionBox.values.map((e) => e.toJson()).toList(),
        'pages': HiveService.pageBox.values.map((e) => e.toJson()).toList(),
        'strokes': HiveService.strokeBox.values.map((e) => e.toJson()).toList(),
        'papers': HiveService.paperBox.values.map((e) => e.toJson()).toList(),
        'moods': HiveService.moodBox.values.map((e) => e.toJson()).toList(),
        'settings': HiveService.settingsBox.values.map((e) => e.toJson()).toList(),
        'audioEntries': HiveService.audioEntryBox.values.map((e) => e.toJson()).toList(),
        'stickers': HiveService.stickerBox.values.map((e) => e.toJson()).toList(),
      },
    };
  }

  /// Serializes the whole datastore to a zip [Uint8List] (pure, testable).
  static Future<Uint8List> exportToBytes() async {
    final Map<String, dynamic> document = await collectAll();
    final Uint8List jsonBytes = Uint8List.fromList(
      utf8.encode(const JsonEncoder.withIndent('  ').convert(document)),
    );
    final Archive archive = Archive()
      ..addFile(ArchiveFile(_documentName, jsonBytes.length, jsonBytes));
    return ZipEncoder().encode(archive) as Uint8List;
  }

  /// One-tap export: builds the zip and triggers a browser download.
  static Future<void> exportAndDownload() async {
    final Uint8List bytes = await exportToBytes();
    if (kIsWeb) {
      WebBridge.downloadBytes(_fileName, bytes);
    } else {
      throw UnsupportedError('Backup download is implemented for web (iOS PWA).');
    }
  }

  // ---------------------------------------------------------------------------
  // Import
  // ---------------------------------------------------------------------------

  /// Restores every box from a backup zip. Returns the number of imported
  /// records, or throws [FormatException] when the document is invalid.
  static Future<int> importFromBytes(Uint8List zipBytes) async {
    final Archive archive = ZipDecoder().decodeBytes(zipBytes);
    final ArchiveFile? document = archive.findFile(_documentName);
    if (document == null) {
      throw FormatException('Backup zip does not contain $_documentName');
    }
    final Map<String, dynamic> json =
        jsonDecode(utf8.decode(document.content as List<int>)) as Map<String, dynamic>;
    final Map<String, dynamic> boxes = (json['boxes'] as Map?)?.cast<String, dynamic>() ?? {};
    if (json['version'] != _version) {
      throw FormatException('Unsupported backup version: ${json['version']}');
    }

    int count = 0;

    await HiveService.folderBox.clear();
    await HiveService.notebookBox.clear();
    await HiveService.coverBox.clear();
    await HiveService.tabSessionBox.clear();
    await HiveService.pageBox.clear();
    await HiveService.strokeBox.clear();
    await HiveService.paperBox.clear();
    await HiveService.moodBox.clear();
    await HiveService.settingsBox.clear();
    await HiveService.audioEntryBox.clear();
    await HiveService.stickerBox.clear();

    for (final json in _list(boxes, 'folders')) {
      final folder = FolderModel.fromJson(json);
      await HiveService.folderBox.put(folder.id, folder);
      count++;
    }
    for (final json in _list(boxes, 'notebooks')) {
      final notebook = NotebookModel.fromJson(json);
      await HiveService.notebookBox.put(notebook.id, notebook);
      count++;
    }
    for (final json in _list(boxes, 'covers')) {
      final cover = BookCoverModel.fromJson(json);
      await HiveService.coverBox.put(cover.textureId, cover);
      count++;
    }
    for (final json in _list(boxes, 'tabSessions')) {
      final session = TabSessionModel.fromJson(json);
      await HiveService.tabSessionBox.put('current', session);
      count++;
    }
    for (final json in _list(boxes, 'pages')) {
      final page = PageModel.fromJson(json);
      await HiveService.pageBox.put(page.id, page);
      count++;
    }
    for (final json in _list(boxes, 'strokes')) {
      final stroke = StrokeModel.fromJson(json);
      await HiveService.strokeBox.put(stroke.id, stroke);
      count++;
    }
    for (final json in _list(boxes, 'papers')) {
      final paper = PaperTemplateModel.fromJson(json);
      await HiveService.paperBox.put(paper.id, paper);
      count++;
    }
    for (final json in _list(boxes, 'moods')) {
      final mood = MoodEntryModel.fromJson(json);
      await HiveService.moodBox.put(mood.id, mood);
      count++;
    }
    for (final json in _list(boxes, 'settings')) {
      final settings = AppSettingsModel.fromJson(json);
      await HiveService.settingsBox.put('current', settings);
      count++;
    }
    for (final json in _list(boxes, 'audioEntries')) {
      final audio = AudioEntryModel.fromJson(json);
      await HiveService.audioEntryBox.put(audio.id, audio);
      count++;
    }
    for (final json in _list(boxes, 'stickers')) {
      final sticker = StickerInstanceModel.fromJson(json);
      await HiveService.stickerBox.put(sticker.id, sticker);
      count++;
    }

    return count;
  }

  static List<Map<String, dynamic>> _list(Map<String, dynamic> boxes, String key) =>
      ((boxes[key] as List?) ?? const []).cast<Map<String, dynamic>>();

  /// Picks a backup zip from the OS (iOS Files app on web) and restores it.
  /// Returns the number of imported records (0 when cancelled).
  static Future<int> importAndRestore() async {
    final FilePickerResult? result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const <String>['zip'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return 0;
    final PlatformFile file = result.files.single;
    Uint8List? bytes = file.bytes;
    if (bytes == null && file.path != null) {
      bytes = await WebBridge.fetchBytes(file.path!);
    }
    if (bytes == null) return 0;
    return importFromBytes(bytes);
  }
}
