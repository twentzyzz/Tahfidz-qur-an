import 'dart:async';
import 'dart:io';

import 'package:just_audio/just_audio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

import 'recorder.dart';

ListenRepeatRecorder createListenRepeatRecorder() => NativeListenRepeatRecorder();

/// Lightweight local recording: no speech model, no account, no uploads.
class NativeListenRepeatRecorder implements ListenRepeatRecorder {
  final AudioRecorder _microphone = AudioRecorder();
  final AudioPlayer _review = AudioPlayer();
  String? _path;
  bool _recording = false;

  @override
  bool get supported => Platform.isAndroid || Platform.isIOS;

  @override
  Future<void> start() async {
    if (!supported) throw const ListenRepeatFailure('unsupported');
    if (!await _microphone.hasPermission()) {
      throw const ListenRepeatFailure('permissionDenied');
    }
    await stopPlayback();
    final directory = Directory(
      '${(await getTemporaryDirectory()).path}/listen-repeat',
    );
    await directory.create(recursive: true);
    final path =
        '${directory.path}/practice-${DateTime.now().microsecondsSinceEpoch}.wav';
    _path = path;
    try {
      await _microphone.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          sampleRate: 16000,
          numChannels: 1,
          autoGain: false,
        ),
        path: path,
      );
      _recording = true;
    } catch (_) {
      _path = null;
      await delete(path);
      throw const ListenRepeatFailure('recordingFailed');
    }
  }

  @override
  Future<String?> stop() async {
    if (!_recording) return null;
    _recording = false;
    try {
      return await _microphone.stop();
    } catch (_) {
      throw const ListenRepeatFailure('recordingFailed');
    }
  }

  @override
  Future<void> play(String path) async {
    try {
      await _review.stop();
      await _review.setFilePath(path);
      unawaited(_review.play().catchError((Object _) {}));
    } catch (_) {
      throw const ListenRepeatFailure('playbackFailed');
    }
  }

  @override
  Future<void> stopPlayback() => _review.stop();

  @override
  Future<void> delete(String path) async {
    final file = File(path);
    if (await file.exists()) await file.delete();
    if (_path == path) _path = null;
  }

  @override
  Future<void> dispose() async {
    try {
      await stop();
      await stopPlayback();
      final path = _path;
      if (path != null) await delete(path);
    } finally {
      await Future.wait([_microphone.dispose(), _review.dispose()]);
    }
  }
}
