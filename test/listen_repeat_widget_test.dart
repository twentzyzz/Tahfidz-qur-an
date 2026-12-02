import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/tahfidz/listen_repeat_page.dart';
import 'package:tahfidz_quran/services/player_controller.dart';

import 'audio_test.dart' show FakePlayer;
import 'listen_repeat_test.dart' show FakeListenRepeatRecorder;
import 'widget_test.dart' show boot;

void main() {
  testWidgets('Listen & Repeat records one verse and proceeds to the next', (t) async {
    await boot(t);
    final root = t.element(find.byType(Scaffold).first);
    final s = Session.of(root);
    final verses = (await t.runAsync(() => s.quran.surah(1)))!.take(2).toList();
    final recorder = FakeListenRepeatRecorder();
    final player = PlayerController(createPlayer: FakePlayer.new);
    addTearDown(player.dispose);

    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => ListenRepeatPage(
          verses: verses,
          recorder: recorder,
          player: player,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('listen-repeat-counter')), findsOneWidget);
    expect(find.textContaining('1 / 2'), findsOneWidget);

    await t.tap(find.byKey(const Key('listen-repeat-listen')));
    await t.pumpAndSettle();
    expect(find.textContaining('Sedang mendengarkan qari'), findsOneWidget);
    await t.tap(find.byKey(const Key('listen-repeat-my-turn')));
    await t.pumpAndSettle();

    await t.ensureVisible(find.byKey(const Key('listen-repeat-record')));
    await t.tap(find.byKey(const Key('listen-repeat-record')));
    await t.pump();
    expect(recorder.recording, isTrue);
    await t.ensureVisible(find.byKey(const Key('listen-repeat-stop')));
    await t.tap(find.byKey(const Key('listen-repeat-stop')));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('listen-repeat-replay')), findsOneWidget);

    await t.scrollUntilVisible(
      find.byKey(const Key('listen-repeat-next')),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('listen-repeat-next')));
    await t.pumpAndSettle();
    expect(find.textContaining('2 / 2'), findsOneWidget);
    expect(recorder.deleted, contains('practice-1.wav'));
    expect(s.store.map('progress'), isEmpty);
    expect(s.store.data['offlineRecitationSessions'], isNull);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
