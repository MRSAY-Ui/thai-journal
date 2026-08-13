import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app.dart';
import 'core/services/hive_service.dart';
import 'presentation/features/canvas/widgets/paper_painter.dart';

/// Entry point (PLAN.md Section 1 - main.dart: Hive.initFlutter(), runApp).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Keep the semantics/accessibility tree on permanently: screen readers can
  // read the app, and it exposes stable aria-labels for browser automation.
  SemanticsBinding.instance.ensureSemantics();

  // Hive on IndexedDB (web) - all boxes opened before the first frame so
  // providers never race the datastore.
  await HiveService.init();

  runApp(const ProviderScope(child: ThaiJournalApp()));

  // Warm the bundled paper-grain texture in the background; PaperPainter uses
  // its procedural speckle fallback until the image is decoded.
  unawaited(PaperPainter.warmUpPaperTexture());
}
