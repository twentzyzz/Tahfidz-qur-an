import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'quran_repository.dart';
import 'audio_offline_service.dart';

const qaris = {
  '01': 'Abdullah Al-Juhany',
  '02': 'Abdul Muhsin Al-Qasim',
  '03': 'Abdurrahman As-Sudais',
  '04': 'Ibrahim Al-Dossari',
  '05': 'Mishary Rashid Alafasy',
  '06': 'Yasser Al-Dosari',
};

class PlayerController extends ChangeNotifier {
  PlayerController({AudioPlayer Function()? createPlayer, this.offlineAudio})
    : _factory = createPlayer ?? AudioPlayer.new;
  final AudioPlayer Function() _factory;
  final AudioOfflineService? offlineAudio;
  AudioPlayer? _engine;
  AudioPlayer get engine => _engine ??= createEngine();
  List<Verse> verses = [];
  int repeats = 1, index = 0, generation = 0;
  bool loading = false, failed = false;
  String qari = '05';
  StreamSubscription<int?>? _indices;
  StreamSubscription<PlayerState>? _states;
  AudioPlayer createEngine() {
    final engine = _factory();
    _indices = engine.currentIndexStream.listen((i) {
      index = i ?? 0;
      notifyListeners();
    });
    _states = engine.playerStateStream.listen((_) {
      notifyListeners();
    });
    return engine;
  }

  Verse? get current => verses.isEmpty ? null : verses[index % verses.length];
  bool get playing =>
      (_engine?.playing ?? false) &&
      _engine?.processingState != ProcessingState.completed;
  static List<Verse> expanded(List<Verse> input, int repeat) => [
    for (var i = 0; i < repeat; i++)
      for (final v in input) v,
  ];
  Future<void> play(
    List<Verse> input,
    String voice,
    int repeat, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoplay = true,
  }) async {
    if (input.isEmpty) return;
    final token = ++generation;
    loading = true;
    failed = false;
    notifyListeners();
    try {
      await engine.stop();
      // Only complete cached files are playable; otherwise stream as before.
      final uris = <Uri>[];
      for (final verse in input) {
        if (token != generation) return;
        final cached = await offlineAudio?.cachedUri(verse, voice);
        final remote = verse.audio[voice];
        if (cached == null && remote == null) {
          throw StateError('Audio unavailable');
        }
        uris.add(cached ?? Uri.parse(remote!));
      }
      if (token != generation) return;
      // MediaItem tags let lock-screen and notification controls display
      // accurate verse/reciter details for downloaded and streaming audio.
      final sources = [
        for (var round = 0; round < repeat; round++)
          for (var verseIndex = 0; verseIndex < input.length; verseIndex++)
            AudioSource.uri(
              uris[verseIndex],
              tag: MediaItem(
                id: '$voice:${input[verseIndex].ref}:$round',
                album: 'Tahfidz Quran • Surah ${input[verseIndex].surah}',
                title: 'Ayat ${input[verseIndex].number}',
                artist: qaris[voice] ?? 'Qari',
              ),
            ),
      ];
      verses = input;
      repeats = repeat;
      qari = voice;
      index = initialIndex.clamp(0, sources.length - 1);
      await engine.setAudioSources(
        sources,
        initialIndex: index,
        initialPosition: initialPosition,
      );
      if (token != generation) return;
      loading = false;
      notifyListeners();
      if (autoplay) {
        unawaited(
          engine.play().catchError((Object e) {
            if (token != generation) return;
            failed = true;
            notifyListeners();
          }),
        );
      }
    } catch (_) {
      if (token == generation) {
        loading = false;
        failed = true;
        notifyListeners();
      }
    }
  }

  Duration get position => _engine?.position ?? Duration.zero;
  Duration get duration => _engine?.duration ?? Duration.zero;
  Stream<Duration> get positionStream =>
      _engine?.positionStream ?? const Stream.empty();
  Stream<Duration?> get durationStream =>
      _engine?.durationStream ?? const Stream.empty();

  Future<void> seek(Duration value) async {
    if (current == null || loading) return;
    try {
      await engine.seek(value);
    } catch (_) {
      failed = true;
      notifyListeners();
    }
  }

  Future<void> changeQari(String voice) async {
    if (current == null) return;
    await play(
      List.of(verses),
      voice,
      repeats,
      initialIndex: index,
      initialPosition: position,
      autoplay: playing,
    );
  }

  Future<void> changeRepeats(int count) async {
    if (current == null) return;
    await play(
      List.of(verses),
      qari,
      count,
      initialIndex: index % verses.length,
      autoplay: playing,
    );
  }

  Future<void> toggle() async {
    final token = generation;
    try {
      if (playing) {
        await engine.pause();
      } else {
        if (engine.processingState == ProcessingState.completed) {
          await engine.seek(Duration.zero, index: 0);
        }
        unawaited(
          engine.play().catchError((Object e) {
            if (token != generation) return;
            failed = true;
            notifyListeners();
          }),
        );
      }
    } catch (_) {
      failed = true;
      notifyListeners();
    }
  }

  Future<void> move(int delta) async {
    try {
      await engine.seek(
        Duration.zero,
        index: (index + delta).clamp(0, verses.length * repeats - 1),
      );
    } catch (_) {
      failed = true;
      notifyListeners();
    }
  }

  Future<void> stop() async {
    generation++;
    await _engine?.stop();
    failed = false;
    verses = [];
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    generation++;
    _indices?.cancel();
    _states?.cancel();
    _engine?.dispose();
    super.dispose();
  }
}
