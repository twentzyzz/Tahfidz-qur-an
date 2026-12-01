import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/audio/offline_audio_page.dart';
import 'package:tahfidz_quran/l10n/app_strings.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/audio_offline_service.dart';
import 'package:tahfidz_quran/services/player_controller.dart';
import 'package:tahfidz_quran/services/prayer_service.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';

import 'widget_test.dart' show boot;

class _FullStorageAudio extends AudioOfflineService {
  int attempts = 0;

  @override
  Future<OfflineAudioSnapshot> snapshot(String voice) async =>
      const OfflineAudioSnapshot({}, 0);

  @override
  Future<void> downloadSurah(List<Verse> verses, String voice) async {
    attempts++;
    if (attempts == 1) throw const OfflineAudioStorageFull();
  }
}

void main() {
  testWidgets('Full storage shows a recovery message and retry action', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final quran = QuranRepository();
    final store = AppStore(await SharedPreferences.getInstance());
    await tester.runAsync(() async {
      await quran.initialize();
      await quran.surah(1);
    });
    final audio = _FullStorageAudio();
    final player = PlayerController(offlineAudio: audio);
    final prayer = PrayerService(store);
    addTearDown(audio.dispose);
    addTearDown(player.dispose);
    addTearDown(prayer.dispose);
    addTearDown(store.dispose);
    await tester.pumpWidget(
      Session(
        store: store,
        quran: quran,
        player: player,
        audioOffline: audio,
        prayer: prayer,
        child: const MaterialApp(
          localizationsDelegates: [AppStrings.delegate],
          home: OfflineAudioPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final download = find.byTooltip('Download chapter audio').first;
    await tester.ensureVisible(download);
    await tester.tap(download);
    await tester.pumpAndSettle();
    expect(find.textContaining('Storage is full'), findsOneWidget);
    await tester.tap(find.byTooltip('Retry download'));
    await tester.pumpAndSettle();
    expect(audio.attempts, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Offline audio manager is reachable from qari selection', (
    tester,
  ) async {
    await boot(tester);
    await tester.tap(find.byTooltip('Pengaturan'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Qari & audio'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.tap(find.text('Qari & audio'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('manage-offline-audio')));
    // This smoke test checks routing. Native storage has no plugin backing in
    // Flutter widget tests, so its loading spinner must not be pumpAndSettle'd.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    expect(find.byType(OfflineAudioPage), findsOneWidget);
    expect(find.text('Audio murottal offline'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
