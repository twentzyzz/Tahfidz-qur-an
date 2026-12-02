import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../player_controller.dart';
import '../quran_repository.dart';
import 'recorder.dart';

enum ListenRepeatPhase { ready, loading, listening, yourTurn, recording, recorded }

/// Orchestrates per-ayah listening and recording without AI scoring.
/// Clips are temporary and deleted on retry, advance, background, or exit.
class ListenRepeatController extends ChangeNotifier {
  ListenRepeatController({
    required this.player,
    required this.recorder,
    required List<Verse> verses,
    required this.voice,
  }) : verses = List<Verse>.unmodifiable(verses) {
    if (verses.isEmpty) throw ArgumentError('At least one verse required');
    player.addListener(_watchQari);
  }

  final PlayerController player;
  final ListenRepeatRecorder recorder;
  final List<Verse> verses;
  String voice;
  int index = 0;
  ListenRepeatPhase phase = ListenRepeatPhase.ready;
  String? clip, error;
  bool busy = false;
  bool _closed = false;
  Future<void>? _running, _closing;
  Timer? _recordTimer;
  int seconds = 0;

  Verse get verse => verses[index];
  bool get hasNext => index < verses.length - 1;

  void _emit() {
    if (!_closed) notifyListeners();
  }

  Future<void> _run(Future<void> Function() action) {
    if (_closed || busy) return Future<void>.value();
    busy = true;
    _emit();
    final future = _execute(action);
    _running = future;
    return future;
  }

  Future<void> _execute(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      error = e is ListenRepeatFailure ? e.code : 'unexpected';
      if (!_closed) phase = ListenRepeatPhase.yourTurn;
    } finally {
      busy = false;
      _emit();
    }
  }

  void _watchQari() {
    if (_closed || phase != ListenRepeatPhase.listening || player.loading) {
      return;
    }
    if (player.current?.ref != verse.ref) return;
    if (player.failed ||
        player.engine.processingState == ProcessingState.completed) {
      error = player.failed ? 'audioFailed' : null;
      phase = ListenRepeatPhase.yourTurn;
      _emit();
    }
  }

  Future<void> _clearClip() async {
    await recorder.stopPlayback();
    final path = clip;
    if (path == null) return;
    await recorder.delete(path);
    clip = null;
  }

  Future<void> _startListening() async {
    error = null;
    phase = ListenRepeatPhase.loading;
    _emit();
    await player.stop();
    await _clearClip();
    await player.play([verse], voice, 1);
    if (_closed) return;
    if (player.failed) {
      error = 'audioFailed';
      phase = ListenRepeatPhase.yourTurn;
    } else {
      phase = ListenRepeatPhase.listening;
    }
    _emit();
    _watchQari();
  }

  Future<void> listen() => _run(_startListening);

  /// A manual fallback also works when playback cannot finish (no network).
  Future<void> yourTurn() => _run(() async {
    if (phase != ListenRepeatPhase.listening &&
        phase != ListenRepeatPhase.yourTurn) {
      return;
    }
    await player.stop();
    error = null;
    phase = ListenRepeatPhase.yourTurn;
  });

  Future<void> chooseVoice(String next) => _run(() async {
    if (!qaris.containsKey(next) || phase == ListenRepeatPhase.recording) {
      return;
    }
    voice = next;
    await _startListening();
  });

  Future<void> startRecording() => _run(() async {
    if (phase != ListenRepeatPhase.yourTurn &&
        phase != ListenRepeatPhase.recorded) {
      return;
    }
    await player.stop(); // Never record the qari through the microphone.
    await _clearClip();
    await recorder.start();
    if (_closed) return;
    phase = ListenRepeatPhase.recording;
    seconds = 0;
    _recordTimer?.cancel();
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_closed || phase != ListenRepeatPhase.recording) return;
      seconds++;
      _emit();
      if (seconds >= 30) unawaited(stopRecording());
    });
  });

  Future<void> stopRecording() => _run(() async {
    if (phase != ListenRepeatPhase.recording) return;
    _recordTimer?.cancel();
    final path = await recorder.stop();
    if (path == null) {
      error = 'recordingFailed';
      phase = ListenRepeatPhase.yourTurn;
    } else {
      clip = path;
      error = null;
      phase = ListenRepeatPhase.recorded;
    }
  });

  Future<void> playRecording() => _run(() async {
    if (phase != ListenRepeatPhase.recorded || clip == null) return;
    await recorder.play(clip!);
  });

  Future<void> next() => _run(() async {
    if (!hasNext || phase == ListenRepeatPhase.recording) return;
    index++;
    await _startListening(); // Next ayah plays its qari automatically.
  });

  /// A recording is discarded when the app leaves the foreground.
  Future<void> discardOnBackground() async {
    final running = _running;
    if (running != null) await running;
    await _run(() async {
      _recordTimer?.cancel();
      await player.stop();
      if (phase == ListenRepeatPhase.recording) {
        clip = await recorder.stop();
      }
      await _clearClip();
      error = null;
      phase = ListenRepeatPhase.yourTurn;
    });
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    _recordTimer?.cancel();
    player.removeListener(_watchQari);
    try {
      await _running;
      await player.stop();
      if (phase == ListenRepeatPhase.recording) {
        clip = await recorder.stop();
      }
      await _clearClip();
    } finally {
      await recorder.dispose();
    }
  }

  @override
  void dispose() {
    unawaited(close().catchError((Object _) {}));
    super.dispose();
  }
}
