abstract interface class ListenRepeatRecorder {
  bool get supported;

  /// Records to a temporary device-only WAV file. Microphone consent is
  /// requested on start, not on page open.
  Future<void> start();
  Future<String?> stop();
  Future<void> play(String path);
  Future<void> stopPlayback();
  Future<void> delete(String path);
  Future<void> dispose();
}

class ListenRepeatFailure implements Exception {
  const ListenRepeatFailure(this.code);
  final String code;
}
