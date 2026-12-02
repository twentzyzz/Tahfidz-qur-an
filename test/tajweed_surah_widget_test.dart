import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/surah/surah_detail_page.dart';
import 'package:tahfidz_quran/features/surah/tajweed_surah_page.dart';
import 'package:tahfidz_quran/services/tajweed_repository.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Surah opens source-matched Tajweed view without changing normal reader', (t) async {
    await boot(t);
    final root = t.element(find.byType(Scaffold).first);
    final session = Session.of(root);
    Navigator.of(root).push(
      MaterialPageRoute<void>(builder: (_) => const SurahDetailPage(number: 1)),
    );
    await t.pumpAndSettle();
    expect(find.byKey(const Key('open-tajweed')), findsOneWidget);

    // Large asset decoding uses an isolate outside widget-test fake time.
    await t.runAsync(() => TajweedRepository.shared());
    await t.tap(find.byKey(const Key('open-tajweed')));
    // A selectable rich text can keep a transient frame callback active.
    // Wait for the target content instead of waiting for all frames to settle.
    final target = find.byKey(const ValueKey('tajweed-text-1:1'));
    for (var tries = 0; tries < 20 && target.evaluate().isEmpty; tries++) {
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      });
      await t.pump(const Duration(milliseconds: 150));
    }
    expect(find.byType(TajweedSurahPage), findsOneWidget);
    expect(find.byKey(const ValueKey('tajweed-text-1:1')), findsOneWidget);
    final text = t.widget<SelectableText>(find.byKey(const ValueKey('tajweed-text-1:1')));
    final source = (await TajweedRepository.shared()).verse(1, 1)!;
    expect(text.textSpan!.toPlainText(), source.text);
    expect(source.text, isNot(equals((await session.quran.surah(1)).first.arabic)));

    final switcher = find.byKey(const Key('tajweed-colors-toggle'));
    await Scrollable.ensureVisible(t.element(switcher), alignment: .35, duration: Duration.zero);
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(switcher);
    await t.pump(const Duration(milliseconds: 300));
    final plainText = t.widget<SelectableText>(find.byKey(const ValueKey('tajweed-text-1:1')));
    expect(plainText.textSpan!.toPlainText(), source.text);
    expect(plainText.textSpan!.children, hasLength(1));

    await t.tap(find.byKey(const ValueKey('tajweed-legend-ikhfa')));
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Ikhfa'), findsWidgets);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
