/// VM / unit-test stub - browser APIs do not exist here.
library;

import 'dart:typed_data';

void downloadBytes(String fileName, Uint8List bytes) {
  // No-op outside the browser.
}

Future<Uint8List?> fetchBytes(String url) async => null;

void vibrate(int milliseconds) {
  // No-op outside the browser.
}
