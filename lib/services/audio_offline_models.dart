class OfflineAudioStorageFull implements Exception {
  const OfflineAudioStorageFull();

  @override
  String toString() => 'Not enough space for offline audio';
}

class OfflineAudioSnapshot {
  const OfflineAudioSnapshot(this.counts, this.bytes);

  final Map<int, int> counts;
  final int bytes;

  int countFor(int surah) => counts[surah] ?? 0;
}
