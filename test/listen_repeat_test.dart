import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tahfidz_quran/services/listen_repeat/controller.dart';
import 'package:tahfidz_quran/services/listen_repeat/recorder.dart';
import 'package:tahfidz_quran/services/player_controller.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';

import 'audio_test.dart' show FakePlayer;

class FakeListenRepeatRecorder implements ListenRepeatRecorder {
  bool denied = false, recording = false, disposed = false, played = false;
  int started = 0, stopped = 0;
  final deleted = <String>[];

  @override
  bool get supported => true;
  @override
  Future<void> start() async {
    if (denied) throw const ListenRepeatFailure('permissionDenied');
    recording = true;
    started++;
  }
  @override
  Future<String?> stop() async {
    if (!recording) return null;
    recording = false;
    stopped++;
    return 'practice-$stopped.wav';
  }
  @override
  Future<void> play(String path) async { played = true; }
  @override
  Future<void> stopPlayback() async {}
  @override
  Future<void> delete(String path) async { deleted.add(path); }
  @override
  Future<void> dispose() async { disposed = true; }
}

class FakeListenRepeatAudio extends FakePlayer {
  final _states = StreamController<PlayerState>.broadcast(sync: true);
  @override
  Stream<PlayerState> get playerStateStream => _states.stream;
  @override
  Future<void> play() async {
    processingState = ProcessingState.ready;
    await super.play();
    _states.add(PlayerState(true, ProcessingState.ready));
  }
  void finishVerse() {
    playing = false;
    processingState = ProcessingState.completed;
    _states.add(PlayerState(false, ProcessingState.completed));
  }
  @override
  Future<void> stop() async {
    await super.stop();
    processingState = ProcessingState.idle;
    _states.add(PlayerState(false, ProcessingState.idle));
  }
  @override
  Future<void> dispose() async { await _states.close(); }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final samples = [
    Verse(1, 1, 'بِسْمِ اللّٰهِ', 'Dengan nama Allah', {'05':'https://example.com/1.mp3'}),
    Verse(1, 2, 'الْحَمْدُ لِلّٰهِ', 'Segala puji bagi Allah', {'05':'https://example.com/2.mp3'}),
  ];

  test('Listen, automatic turn, record, review and auto-listen next verse', () async {
    final audio = FakeListenRepeatAudio();
    final player = PlayerController(createPlayer: () => audio);
    final recorder = FakeListenRepeatRecorder();
    final session = ListenRepeatController(
      player: player, recorder: recorder, verses: samples, voice: '05',
    );

    await session.listen();
    expect(session.phase, ListenRepeatPhase.listening);
    expect(player.current!.ref, '1:1');
    audio.finishVerse();
    expect(session.phase, ListenRepeatPhase.yourTurn);

    await session.startRecording();
    expect(session.phase, ListenRepeatPhase.recording);
    expect(recorder.recording, isTrue);
    expect(player.current, isNull);
    await session.stopRecording();
    expect(session.phase, ListenRepeatPhase.recorded);
    expect(session.clip, 'practice-1.wav');
    await session.playRecording();
    expect(recorder.played, isTrue);

    await session.next();
    expect(session.index, 1);
    expect(session.verse.ref, '1:2');
    expect(session.phase, ListenRepeatPhase.listening);
    expect(recorder.deleted, contains('practice-1.wav'));
    expect(session.clip, isNull);

    await session.close();
    expect(recorder.disposed, isTrue);
    session.dispose();
    player.dispose();
  });

  test('Microphone refusal leaves manual practice usable', () async {
    final audio = FakeListenRepeatAudio();
    final player = PlayerController(createPlayer: () => audio);
    final recorder = FakeListenRepeatRecorder()..denied = true;
    final session = ListenRepeatController(
      player: player, recorder: recorder, verses: samples, voice: '05',
    );
    await session.listen();
    await session.yourTurn();
    await session.startRecording();
    expect(session.error, 'permissionDenied');
    expect(session.phase, ListenRepeatPhase.yourTurn);
    await session.next();
    expect(session.index, 1);
    await session.close();
    session.dispose();
    player.dispose();
  });

  test('Background removes microphone clip without saving anything', () async {
    final audio = FakeListenRepeatAudio();
    final player = PlayerController(createPlayer: () => audio);
    final recorder = FakeListenRepeatRecorder();
    final session = ListenRepeatController(
      player: player, recorder: recorder, verses: samples, voice: '05',
    );
    await session.listen();
    await session.yourTurn();
    await session.startRecording();
    await session.discardOnBackground();
    expect(session.phase, ListenRepeatPhase.yourTurn);
    expect(recorder.deleted, contains('practice-1.wav'));
    expect(session.clip, isNull);
    await session.close();
    session.dispose();
    player.dispose();
  });
}
