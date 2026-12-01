import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:tahfidz_quran/services/player_controller.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/surah/mushaf_reader.dart';
import 'package:tahfidz_quran/features/surah/surah_detail_page.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';

import 'widget_test.dart' show boot;
import 'audio_test.dart' show FakePlayer;

class _TrackingPlayer extends FakePlayer {
  final indexes = StreamController<int?>.broadcast(sync: true);
  final states = StreamController<PlayerState>.broadcast(sync: true);

  @override
  Stream<int?> get currentIndexStream => indexes.stream;
  @override
  Stream<PlayerState> get playerStateStream => states.stream;

  @override
  Future<void> play() async {
    await super.play();
    states.add(PlayerState(true, ProcessingState.ready));
  }

  void advanceTo(int index) {
    seekIndex = index;
    indexes.add(index);
  }

  @override
  Future<void> dispose() async {
    await indexes.close();
    await states.close();
  }
}


void main() {
  test('Mushaf leaf capacity adjusts to screen space and font size', () {
    final large = mushafCharacterBudget(
      width: 450,
      height: 650,
      fontSize: 28,
      textScale: 1,
    );
    final narrow = mushafCharacterBudget(
      width: 320,
      height: 420,
      fontSize: 28,
      textScale: 1,
    );
    final largerFont = mushafCharacterBudget(
      width: 450,
      height: 650,
      fontSize: 48,
      textScale: 1,
    );
    expect(large, greaterThan(narrow));
    expect(large, greaterThan(largerFont));
  });

  test('Mushaf reading leaves preserve Quran source ayat and their order', () {
    final verses = [
      Verse(1, 1, 'بِسْمِ اللّٰهِ', 'With the name', {}),
      Verse(1, 2, 'الْحَمْدُ لِلّٰهِ', 'Praise', {}),
      Verse(1, 3, 'الرَّحْمَٰنِ', 'Merciful', {}),
    ];
    final leaves = mushafReadingLeaves(verses, maxCharacters: 22);
    expect(leaves.length, greaterThan(1));
    expect(leaves.expand((leaf) => leaf).toList(), orderedEquals(verses));
    expect(mushafReadingLeaves(verses, maxCharacters: 600).length, 1);
    expect(mushafReadingLeaves([]), isEmpty);
  });

  testWidgets('Al-Quran shows multi-ayah mushaf leaves and verse detail actions',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await boot(tester);

    final root = tester.element(find.byType(Scaffold).first);
    final session = Session.of(root);
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => const SurahDetailPage(number: 1, initialVerse: 2),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    expect(find.byType(MushafReader), findsOneWidget);
    expect(find.byKey(const Key('mushaf-page-view')), findsOneWidget);
    expect(find.byKey(const Key('mushaf-leaf-0')), findsOneWidget);
    expect(find.text('Al-Fatihah • 2'), findsOneWidget);
    final arabic = find.byWidgetPredicate(
      (widget) => widget is SelectableText &&
          (widget.textSpan?.toPlainText() ?? '').contains('بِسْمِ'),
    );
    expect(arabic, findsOneWidget);

    await tester.tap(find.byTooltip('Detail ayat'));
    await tester.pumpAndSettle();
    expect(find.text('Makna ayat'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Sudah hafal'),
      180,
      scrollable: find.descendant(
        of: find.byKey(const Key('mushaf-verse-detail-list')),
        matching: find.byType(Scrollable),
      ).first,
      maxScrolls: 20,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sudah hafal'));
    await tester.pumpAndSettle();
    expect(session.store.map('progress')['1:2'], 'done');

    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Juz remains an entirely vertical ayah list', (tester) async {
    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    final session = Session.of(root);
    await tester.runAsync(() => session.quran.juzVerses(1));
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => const SurahDetailPage(juz: 1),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(MushafReader), findsNothing);
    expect(find.byKey(const Key('mushaf-page-view')), findsNothing);
    expect(find.byType(CustomScrollView), findsOneWidget);
    expect(find.byKey(const ValueKey('verse-1:1')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
  testWidgets('Mushaf page turns and remembers the selected ayat after resizing',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    final session = Session.of(root);
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => const SurahDetailPage(number: 1, initialVerse: 2),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await tester.pumpAndSettle();

    final oldLeafCount = tester.widget<Text>(
      find.byKey(const Key('mushaf-leaf-count')),
    ).data!;
    expect(find.byKey(const Key('mushaf-reading-progress')), findsOneWidget);
    expect(find.text('Al-Fatihah • 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Ukuran teks Arab'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mushaf-font-slider')), findsOneWidget);
    Navigator.of(tester.element(find.byType(BottomSheet))).pop();
    await tester.pumpAndSettle();

    await session.store.set('arabicSize', 52);
    await tester.pumpAndSettle();
    final resizedLeafCount = tester.widget<Text>(
      find.byKey(const Key('mushaf-leaf-count')),
    ).data!;
    expect(resizedLeafCount, isNot(equals(oldLeafCount)));
    expect(find.text('Al-Fatihah • 2'), findsOneWidget);

    await tester.tap(find.byTooltip('Lembar berikutnya'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('mushaf-page-view')), findsOneWidget);
    expect(find.text('Al-Fatihah • 2'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Play complete surah follows the reciter across ayat and leaves',
      (tester) async {
    tester.view.physicalSize = const Size(360, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await boot(tester);

    final root = tester.element(find.byType(Scaffold).first);
    final session = Session.of(root);
    await session.store.set('arabicSize', 56);
    final verses = (await tester.runAsync(() => session.quran.surah(1)))!;
    final audio = _TrackingPlayer();
    final player = PlayerController(createPlayer: () => audio);
    addTearDown(player.dispose);
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => Session(
          store: session.store,
          quran: session.quran,
          player: player,
          audioOffline: session.audioOffline,
          prayer: session.prayer,
          child: Scaffold(
            body: MushafReader(verses: verses, initialVerse: 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final startingLeaf = tester.widget<Text>(
      find.byKey(const Key('mushaf-leaf-count')),
    ).data;
    expect(find.text('Al-Fatihah • 1'), findsOneWidget);

    // A full-surah queue is what the "Putar seluruh surah" control creates.
    await player.play(verses, '05', 1);
    await tester.pumpAndSettle();
    debugPrint('AUDIO-FOLLOW TEST: playing=${player.playing} loading=${player.loading} failed=${player.failed} current=${player.current?.ref} listeners=${player.hasListeners} label=${tester.widget<Text>(find.byKey(const Key('mushaf-leaf-count'))).data}');
    expect(find.text('Ayat 1 / 7'), findsOneWidget);
    audio.advanceTo(1);
    await tester.pumpAndSettle();
    expect(find.text('Al-Fatihah • 2'), findsOneWidget);
    expect(find.text('Ayat 2 / 7'), findsOneWidget);
    // Longer ayat can be on different leaves: no manual swiping required.
    audio.advanceTo(6);
    await tester.pumpAndSettle();
    expect(find.text('Al-Fatihah • 7'), findsOneWidget);
    final finalLeaf = tester.widget<Text>(
      find.byKey(const Key('mushaf-leaf-count')),
    ).data;
    expect(finalLeaf, isNot(startingLeaf));
    expect(finalLeaf, 'Ayat 7 / 7');

    await player.changeQari('03');
    await tester.pumpAndSettle();
    audio.advanceTo(0);
    await tester.pumpAndSettle();
    expect(find.text('Al-Fatihah • 1'), findsOneWidget);
    expect(find.text('Ayat 1 / 7'), findsOneWidget);
    await player.stop();
    await tester.pumpAndSettle();
    expect(find.text('Ayat 1 / 7'), findsNothing);
    expect(find.textContaining('Lembar '), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Audio from a partial verse queue does not move the full mushaf',
      (tester) async {
    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    final session = Session.of(root);
    final verses = (await tester.runAsync(() => session.quran.surah(1)))!;
    final audio = _TrackingPlayer();
    final player = PlayerController(createPlayer: () => audio);
    addTearDown(player.dispose);
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => Session(
          store: session.store,
          quran: session.quran,
          player: player,
          audioOffline: session.audioOffline,
          prayer: session.prayer,
          child: Scaffold(
            body: MushafReader(verses: verses, initialVerse: 1),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await player.play(verses.sublist(0, 2), '05', 1);
    audio.advanceTo(1);
    await tester.pumpAndSettle();
    expect(find.text('Al-Fatihah • 1'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

}
