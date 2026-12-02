import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/features/surah/surah_detail_page.dart';
import 'package:tahfidz_quran/features/surah/tajweed_surah_page.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Surah reader opens the separate Tajwid page', (t) async {
    await boot(t);
    final root = t.element(find.byType(Scaffold).first);
    Navigator.of(root).push(
      MaterialPageRoute<void>(builder: (_) => const SurahDetailPage(number: 1)),
    );
    await t.pumpAndSettle();
    final action = find.byKey(const Key('open-tajweed'));
    expect(action, findsOneWidget);
    await t.tap(action);
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(); // Advance the route without waiting on large assets.
    expect(find.byType(TajweedSurahPage), findsOneWidget);
    expect(find.text('Tajwid Berwarna'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
