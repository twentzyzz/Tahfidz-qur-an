// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tahfidz_quran/services/audio_offline_service.dart';
import 'package:tahfidz_quran/services/player_controller.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';

import 'audio_test.dart' show FakePlayer;

List<int> mp3Frame() => [0xff, 0xfb, 0x90, 0x64, ...List.filled(413, 0)];

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'Downloads use local audio, skip existing files and allow deletion',
    () async {
      final temp = await Directory.systemTemp.createTemp('tahfidz_audio_');
      addTearDown(() => temp.delete(recursive: true));
      final q = QuranRepository();
      await q.initialize();
      final verses = (await q.surah(1)).take(2).toList();
      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        expect(request.url.host, 'cdn.equran.id');
        return http.Response.bytes(
          mp3Frame(),
          200,
          headers: {'content-type': 'audio/mpeg'},
        );
      });
      final offline = AudioOfflineService(
        client: client,
        directoryProvider: () async => temp,
      );
      addTearDown(offline.dispose);
      await offline.downloadSurah(verses, '05');
      expect(requests, 2);
      expect(offline.completed, 2);
      expect((await offline.snapshot('05')).countFor(1), 2);
      expect((await offline.cachedUri(verses.first, '05'))?.scheme, 'file');
      await offline.downloadSurah(verses, '05');
      expect(requests, 2);

      final fake = FakePlayer();
      final player = PlayerController(
        createPlayer: () => fake,
        offlineAudio: offline,
      );
      await player.play(verses, '05', 1);
      expect(
        fake.sources.map((source) => (source as UriAudioSource).uri.scheme),
        everyElement('file'),
      );
      await offline.deleteSurah(1, '05');
      expect((await offline.snapshot('05')).countFor(1), 0);
      await player.play(verses, '05', 1);
      expect(
        (fake.sources.first as UriAudioSource).uri.toString(),
        verses.first.audio['05'],
      );
      await player.stop();
      player.dispose();
      client.close();
    },
  );

  test('HTTP failures never leave a playable partial file', () async {
    final temp = await Directory.systemTemp.createTemp('tahfidz_fail_');
    addTearDown(() => temp.delete(recursive: true));
    final q = QuranRepository();
    await q.initialize();
    final verse = (await q.surah(1)).first;
    final offline = AudioOfflineService(
      client: MockClient((_) async => http.Response('missing', 404)),
      directoryProvider: () async => temp,
    );
    addTearDown(offline.dispose);
    await expectLater(
      offline.downloadSurah([verse], '05'),
      throwsA(isA<HttpException>()),
    );
    expect(offline.isDownloading, false);
    expect(await offline.cachedUri(verse, '05'), isNull);
    expect((await offline.snapshot('05')).countFor(1), 0);
  });

  test('Cancel keeps cache free of unfinished audio', () async {
    final temp = await Directory.systemTemp.createTemp('tahfidz_cancel_');
    addTearDown(() => temp.delete(recursive: true));
    final q = QuranRepository();
    await q.initialize();
    final verses = (await q.surah(1)).take(2).toList();
    final offline = AudioOfflineService(
      client: MockClient((_) async {
        await Future<void>.delayed(const Duration(milliseconds: 10));
        return http.Response.bytes(
          mp3Frame(),
          200,
          headers: {'content-type': 'audio/mpeg'},
        );
      }),
      directoryProvider: () async => temp,
    );
    addTearDown(offline.dispose);
    final loading = offline.downloadSurah(verses, '05');
    offline.cancel();
    await loading;
    expect(offline.isDownloading, false);
    expect((await offline.snapshot('05')).countFor(1), 0);
  });

  test(
    'Retries incomplete responses and replaces corrupted cached audio',
    () async {
      final temp = await Directory.systemTemp.createTemp('tahfidz_retry_');
      addTearDown(() => temp.delete(recursive: true));
      final q = QuranRepository();
      await q.initialize();
      final verse = (await q.surah(1)).first;
      var requests = 0;
      final offline = AudioOfflineService(
        client: MockClient.streaming((_, _) async {
          requests++;
          final frame = mp3Frame();
          return http.StreamedResponse(
            Stream.value(frame),
            200,
            contentLength: requests == 1 ? 1000 : frame.length,
            headers: {'content-type': 'audio/mpeg'},
          );
        }),
        directoryProvider: () async => temp,
      );
      addTearDown(offline.dispose);
      await offline.downloadSurah([verse], '05');
      expect(requests, 2);
      final file = File.fromUri((await offline.cachedUri(verse, '05'))!);
      final modified = mp3Frame()..[100] = 1;
      await file.writeAsBytes(modified);
      expect(await offline.cachedUri(verse, '05'), isNull);
      expect((await offline.snapshot('05')).countFor(1), 0);
      await offline.downloadSurah([verse], '05');
      expect(requests, 3);
      expect(await file.readAsBytes(), mp3Frame());
      expect(await offline.cachedUri(verse, '05'), file.uri);
    },
  );

  test('Reports full storage and clears the active download', () async {
    final q = QuranRepository();
    await q.initialize();
    final verse = (await q.surah(1)).first;
    final offline = AudioOfflineService(
      directoryProvider: () async {
        throw const FileSystemException(
          'Disk full',
          '',
          OSError('Disk full', 28),
        );
      },
    );
    addTearDown(offline.dispose);
    await expectLater(
      offline.downloadSurah([verse], '05'),
      throwsA(isA<OfflineAudioStorageFull>()),
    );
    expect(offline.isDownloading, isFalse);
    expect(offline.completed, 0);
  });
}
