import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/player_controller.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';
import 'package:tahfidz_quran/widgets/audio_repeat_settings.dart';
import 'package:just_audio/just_audio.dart';

import 'audio_test.dart' show FakePlayer;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final verses = [
    Verse(1, 1, 'Arab 1', 'Arti 1', {'05': 'https://example.com/1',
      '03': 'https://example.com/qari3/1'}),
    Verse(1, 2, 'Arab 2', 'Arti 2', {'05': 'https://example.com/2',
      '03': 'https://example.com/qari3/2'}),
  ];

  test('Range mode repeats the entire selection, verse mode repeats each ayah', () {
    expect(
      PlayerController.expanded(verses, 3).map((v) => v.ref),
      ['1:1', '1:2', '1:1', '1:2', '1:1', '1:2'],
    );
    expect(
      PlayerController.expanded(verses, 3, mode: RepeatMode.verse)
          .map((v) => v.ref),
      ['1:1', '1:1', '1:1', '1:2', '1:2', '1:2'],
    );
    expect(() => PlayerController.expanded(verses, 0), throwsRangeError);
    expect(() => PlayerController.expanded(verses, 21), throwsRangeError);
  });

  test('Player uses each-verse repetition without duplicating Verse objects', () async {
    final engine = FakePlayer();
    final player = PlayerController(createPlayer: () => engine);
    addTearDown(player.dispose);
    await player.play(verses, '05', 3, mode: RepeatMode.verse);
    expect(player.failed, false);
    expect(player.repeats, 3);
    expect(player.repeatMode, RepeatMode.verse);
    expect(engine.sources.length, 6);
    expect(
      engine.sources.map((s) => (s as UriAudioSource).uri.toString()),
      [
        'https://example.com/1', 'https://example.com/1',
        'https://example.com/1', 'https://example.com/2',
        'https://example.com/2', 'https://example.com/2',
      ],
    );
    player.index = 4;
    expect(player.current?.ref, '1:2');

    await player.changeQari('03');
    expect(engine.seekIndex, 4);
    expect(player.current?.ref, '1:2');
    expect(player.repeatMode, RepeatMode.verse);
    expect((engine.sources[4] as UriAudioSource).uri.toString(),
        'https://example.com/qari3/2');

    await player.changeRepeats(2, mode: RepeatMode.range);
    expect(player.repeatMode, RepeatMode.range);
    expect(engine.sources.length, 4);
    expect(engine.seekIndex, 1);
    expect(player.current?.ref, '1:2');
    await player.stop();
    expect(player.current, isNull);
  });

  test('Settings persist across sessions, with safe legacy defaults', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs);
    expect(audioRepeatCount(store), 1);
    expect(audioRepeatMode(store), RepeatMode.range);
    await store.update((next) {
      next['audioRepeatCount'] = 12;
      next['audioRepeatMode'] = 'verse';
    });
    final reloaded = AppStore(prefs);
    expect(audioRepeatCount(reloaded), 12);
    expect(audioRepeatMode(reloaded), RepeatMode.verse);
    await reloaded.update((next) {
      next['audioRepeatCount'] = 999;
      next['audioRepeatMode'] = 'invalid';
    });
    final invalid = AppStore(prefs);
    expect(audioRepeatCount(invalid), 1);
    expect(audioRepeatMode(invalid), RepeatMode.range);
    store.dispose();
    reloaded.dispose();
    invalid.dispose();
  });

  test('QuranRepository only caches eight recently visited surahs', () async {
    final quran = QuranRepository();
    await quran.initialize();
    final first = await quran.surah(1);
    expect(identical(first, await quran.surah(1)), isTrue);
    for (var surah = 2; surah <= 9; surah++) {
      await quran.surah(surah);
    }
    final loadedAgain = await quran.surah(1);
    expect(identical(first, loadedAgain), isFalse);
    expect(loadedAgain.first.ref, '1:1');
    // Previously loaded verses still remain valid when held by an open UI.
    expect(first.first.arabic, loadedAgain.first.arabic);
  });
}
