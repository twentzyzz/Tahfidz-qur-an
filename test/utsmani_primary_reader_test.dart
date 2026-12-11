import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/surah/mushaf_reader.dart';
import 'package:tahfidz_quran/features/surah/surah_detail_page.dart';
import 'package:tahfidz_quran/services/uthmani_text_repository.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Al-Quran primary reader shows verified Uthmani Hafs Arabic',
      (tester) async {
    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    // Widget tests use a fake async clock. Loading bundled assets must run
    // in real async mode, otherwise this await can hang indefinitely.
    final edition = (await tester.runAsync(UthmaniTextRepository.shared))!;

    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => const SurahDetailPage(number: 1),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Session.of(root).quran.surah(1);
    });
    await tester.pumpAndSettle();

    final reader = tester.widget<MushafReader>(find.byType(MushafReader));
    expect(reader.verses, hasLength(7));
    for (final verse in reader.verses) {
      expect(verse.arabic, edition.verse(verse.surah, verse.number)!);
    }
    expect(find.byKey(const Key('uthmani-primary-label')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('Hafalan vertical reader uses Uthmani Hafs and retains controls',
      (tester) async {
    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    Navigator.of(root).push(
      MaterialPageRoute<void>(
        builder: (_) => const SurahDetailPage(number: 1, memorize: true),
      ),
    );
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await Session.of(root).quran.surah(1);
    });
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('uthmani-vertical-label')), findsOneWidget);
    expect(find.text('Pilih Qari'), findsOneWidget);
    expect(find.byKey(const Key('open-listen-repeat')), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

}
