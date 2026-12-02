import 'recorder.dart';

ListenRepeatRecorder createListenRepeatRecorder() => UnsupportedListenRepeatRecorder();

class UnsupportedListenRepeatRecorder implements ListenRepeatRecorder {
  @override
  bool get supported => false;
  @override
  Future<void> start() async => throw const ListenRepeatFailure('unsupported');
  @override
  Future<String?> stop() async => null;
  @override
  Future<void> play(String path) async =>
      throw const ListenRepeatFailure('unsupported');
  @override
  Future<void> stopPlayback() async {}
  @override
  Future<void> delete(String path) async {}
  @override
  Future<void> dispose() async {}
}
