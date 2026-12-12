import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/dua/daily_dua_page.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Daily Dua search, favorite, detail and copy are reachable offline',
      (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    final store = Session.of(root).store;
    Navigator.of(root).push(
      MaterialPageRoute<void>(builder: (_) => const DailyDuaPage()),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('daily-dua-page')), findsOneWidget);
    expect(find.byKey(const Key('daily-dua-results')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('daily-dua-search')), 'tidur');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dua-card-sebelum-tidur')),
        findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('dua-favorite-sebelum-tidur')));
    await tester.pumpAndSettle();
    expect(store.map('dailyDuaFavorites')['sebelum-tidur'], true);

    await tester.tap(find.byKey(const Key('daily-dua-favorites-filter')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dua-card-sebelum-tidur')),
        findsOneWidget);
    expect(find.byKey(const ValueKey('dua-card-bangun-tidur')),
        findsNothing);

    await tester.tap(find.byKey(const ValueKey('dua-card-sebelum-tidur')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('daily-dua-detail')), findsOneWidget);
    expect(find.byKey(const Key('daily-dua-arabic')), findsOneWidget);
    expect(find.byKey(const Key('daily-dua-meaning')), findsOneWidget);
    expect(find.text('Sahih al-Bukhari 6324'), findsOneWidget);
    // The detail screen is lazily built. Scroll until the copy button is
    // actually in the viewport before trying to tap it.
    await tester.scrollUntilVisible(
      find.byKey(const Key('daily-dua-copy')),
      220,
      scrollable: find.descendant(
        of: find.byKey(const Key('daily-dua-detail-content')),
        matching: find.byType(Scrollable),
      ).first,
      maxScrolls: 20,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('daily-dua-copy')));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Daily Dua remains usable on a narrow screen with large text',
      (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.6;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    Navigator.of(root).push(
      MaterialPageRoute<void>(builder: (_) => const DailyDuaPage()),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('daily-dua-search')), findsOneWidget);
    await tester.enterText(find.byKey(const Key('daily-dua-search')), 'parents');
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('dua-card-untuk-orang-tua')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
