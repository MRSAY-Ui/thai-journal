/// Web implementation of the bridge - real browser interop via package:web.
library;

import 'dart:js_interop';
import 'dart:typed_data';

import 'package:web/web.dart' as web;

void downloadBytes(String fileName, Uint8List bytes) {
  final web.Blob blob = web.Blob(<web.BlobPart>[bytes.toJS].toJS);
  final String url = web.URL.createObjectURL(blob);
  final web.HTMLAnchorElement anchor = web.HTMLAnchorElement()
    ..href = url
    ..download = fileName;
  web.document.body?.appendChild(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}

Future<Uint8List?> fetchBytes(String url) async {
  final web.Response response = await web.window.fetch(url.toJS).toDart;
  if (!response.ok) return null;
  final JSArrayBuffer buffer = await response.arrayBuffer().toDart;
  return buffer.toDart.asUint8List();
}

void vibrate(int milliseconds) {
  web.window.navigator.vibrate(<int>[milliseconds].map((i) => i.toJS).toList().toJS);
}
