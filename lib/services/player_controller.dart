import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';
import 'package:just_audio_background/just_audio_background.dart';

import 'quran_repository.dart';
import 'audio_offline_service.dart';

/// Repeat the entire selection, or complete each ayah N times first.
enum RepeatMode { range, verse }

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
  static const maxRepeatCount = 20;
  int repeats = 1, index = 0, generation = 0;
  RepeatMode repeatMode = RepeatMode.range;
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

  int get queueLength => verses.length * repeats;
  int get currentVerseIndex => verses.isEmpty
      ? 0
      : repeatMode == RepeatMode.verse
          ? (index ~/ repeats).clamp(0, verses.length - 1)
          : index % verses.length;
  Verse? get current => verses.isEmpty ? null : verses[currentVerseIndex];
  bool get playing =>
      (_engine?.playing ?? false) &&
      _engine?.processingState != ProcessingState.completed;
  static List<Verse> expanded(
    List<Verse> input,
    int repeat, {
    RepeatMode mode = RepeatMode.range,
  }) {
    if (repeat < 1 || repeat > maxRepeatCount) {
      throw RangeError.range(repeat, 1, maxRepeatCount, 'repeat');
    }
    return [
      if (mode == RepeatMode.range)
        for (var round = 0; round < repeat; round++) ...input
      else
        for (final verse in input)
          for (var round = 0; round < repeat; round++) verse,
    ];
  }

  static int verseIndexFor(
    int queueIndex,
    int verseCount,
    int repeat, {
    RepeatMode mode = RepeatMode.range,
  }) => mode == RepeatMode.range
      ? queueIndex % verseCount
      : queueIndex ~/ repeat;
  Future<void> play(
    List<Verse> input,
    String voice,
    int repeat, {
    int initialIndex = 0,
    Duration initialPosition = Duration.zero,
    bool autoplay = true,
    RepeatMode mode = RepeatMode.range,
  }) async {
    if (input.isEmpty) return;
    if (repeat < 1 || repeat > maxRepeatCount) {
      throw RangeError.range(repeat, 1, maxRepeatCount, 'repeat');
    }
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
      // Compute the position instead of duplicating Verse objects or
      // building a second expanded Verse list in memory.
      final sources = <AudioSource>[
        for (var i = 0; i < input.length * repeat; i++)
          AudioSource.uri(
            uris[verseIndexFor(i, input.length, repeat, mode: mode)],
            tag: MediaItem(
              id: '$voice:${input[verseIndexFor(i, input.length, repeat, mode: mode)].ref}:$i',
              album: 'Mushaf • Surah ${input[verseIndexFor(i, input.length, repeat, mode: mode)].surah}',
              title: 'Ayat ${input[verseIndexFor(i, input.length, repeat, mode: mode)].number}',
              artist: qaris[voice] ?? 'Qari',
            ),
          ),
      ];
      verses = input;
      repeats = repeat;
      repeatMode = mode;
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
      verses,
      voice,
      repeats,
      initialIndex: index,
      mode: repeatMode,
      initialPosition: position,
      autoplay: playing,
    );
  }

  Future<void> changeRepeats(int count, {RepeatMode? mode}) async {
    if (current == null) return;
    final nextMode = mode ?? repeatMode;
    final verseIndex = currentVerseIndex;
    await play(
      verses,
      qari,
      count,
      initialIndex: nextMode == RepeatMode.verse
          ? verseIndex * count
          : verseIndex,
      autoplay: playing,
      mode: nextMode,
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
        index: (index + delta).clamp(0, queueLength - 1),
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
