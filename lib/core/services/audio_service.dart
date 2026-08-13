import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';

import 'web_bridge.dart';

/// Audio recording & playback bridge (PLAN.md Sections 1 & 6 - audio_service.dart).
///
/// Recording goes through the `record` package, which uses the Web Audio API
/// `MediaRecorder` on web and returns a blob URL; playback uses
/// `audioplayers` with an in-memory [BytesSource]. The produced [Uint8List]
/// is stored inside [AudioEntryModel] (IndexedDB on web).
class AudioService {
  AudioService._();

  static final AudioRecorder _recorder = AudioRecorder();
  static final AudioPlayer _player = AudioPlayer();

  static bool _recording = false;
  static bool _playing = false;

  static bool get isRecording => _recording;
  static bool get isPlaying => _playing;

  /// Stream of playback position (milliseconds).
  static Stream<Duration> get onPositionChanged => _player.onPositionChanged;

  /// Fires when playback finishes.
  static Stream<void> get onComplete => _player.onPlayerComplete;

  // ---------------------------------------------------------------------------
  // Recording
  // ---------------------------------------------------------------------------
  static Future<bool> startRecording() async {
    if (_recording) return false;
    final bool hasPermission = await _recorder.hasPermission();
    if (!hasPermission) return false;
    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.aacLc,
        bitRate: 128000,
        sampleRate: 44100,
      ),
      // The path parameter is required by record >= 5.x on IO platforms;
      // it is ignored on web (MediaRecorder returns a blob URL instead).
      path: kIsWeb ? '' : '${Directory.systemTemp.path}/bantukjai_recording.aac',
    );
    _recording = true;
    return true;
  }

  /// Stops recording and returns the raw audio bytes (webm/aac on web,
  /// platform-encoded on mobile), or null when nothing was captured.
  static Future<Uint8List?> stopRecording() async {
    if (!_recording) return null;
    final String? path = await _recorder.stop();
    _recording = false;
    if (path == null || path.isEmpty) return null;
    return _readBytes(path);
  }

  static Future<void> cancelRecording() async {
    if (!_recording) return;
    await _recorder.cancel();
    _recording = false;
  }

  /// Resolves the blob URL / file path produced by [stopRecording] into bytes.
  static Future<Uint8List?> _readBytes(String pathOrUrl) async {
    if (!kIsWeb) {
      final File file = File(pathOrUrl);
      if (!await file.exists()) return null;
      return file.readAsBytes();
    }
    // Web: the recorder returns a `blob:` URL - fetch it as an ArrayBuffer.
    return WebBridge.fetchBytes(pathOrUrl);
  }

  // ---------------------------------------------------------------------------
  // Playback
  // ---------------------------------------------------------------------------
  static Future<void> playBytes(Uint8List bytes) async {
    await _player.stop();
    await _player.play(BytesSource(bytes));
    _playing = true;
    // Track completion so UI can reset.
    _player.onPlayerComplete.listen((_) => _playing = false);
  }

  static Future<void> pause() async {
    await _player.pause();
    _playing = false;
  }

  static Future<void> resume() async {
    await _player.resume();
    _playing = true;
  }

  static Future<void> seek(Duration position) => _player.seek(position);

  static Future<void> stopPlayback() async {
    await _player.stop();
    _playing = false;
  }

  static Future<void> dispose() async {
    if (_recording) {
      await _recorder.cancel();
      _recording = false;
    }
    await _player.dispose();
  }
}
