import 'dart:io';

import 'package:appnote/app.dart';
import 'package:appnote/core/services/hive_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';

void main() {
  setUpAll(() async {
    // Boot Hive against a temp dir (widget tests have no path_provider /
    // IndexedDB), mirroring HiveService.init() minus the Flutter init.
    final tempDir = await Directory.systemTemp.createTemp('appnote_hive_test');
    Hive.init(tempDir.path);
    HiveService.registerAdapters();
    await HiveService.openBoxes();
  });

  tearDownAll(() async {
    await Hive.close();
  });

  testWidgets('ThaiJournalApp renders the Thai bookshelf placeholder',
      (tester) async {
    await tester.pumpWidget(const ProviderScope(child: ThaiJournalApp()));
    await tester.pumpAndSettle();

    // App title from the Thai ARB (appTitle = 'บันทึกใจ').
    expect(find.text('บันทึกใจ'), findsWidgets);
    // Empty-state copy proves localization is wired.
    expect(find.text('ยังไม่มีสมุดบันทึก'), findsOneWidget);
    expect(find.text('แตะ + เพื่อสร้างสมุดเล่มแรกของคุณ'), findsOneWidget);
  });
}
