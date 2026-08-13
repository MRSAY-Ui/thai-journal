import 'dart:typed_data';

import 'web_bridge_stub.dart'
    if (dart.library.js_interop) 'web_bridge_web.dart' as impl;

/// Platform bridge for browser-only operations (download, blob fetch,
/// vibration).
///
/// The web implementation uses `package:web` + `dart:js_interop`, which only
/// compile on web; the stub keeps the VM (unit tests, `flutter test`)
/// compiling without the browser APIs.
abstract final class WebBridge {
  /// Downloads [bytes] as [fileName] via an anchor + blob URL (web only).
  static void downloadBytes(String fileName, Uint8List bytes) =>
      impl.downloadBytes(fileName, bytes);

  /// Fetches a `blob:` / http URL and returns its raw bytes.
  static Future<Uint8List?> fetchBytes(String url) => impl.fetchBytes(url);

  /// Vibrates the device for [milliseconds] (web only, no-op elsewhere).
  static void vibrate(int milliseconds) => impl.vibrate(milliseconds);
}
