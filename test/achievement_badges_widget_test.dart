import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/progress/achievement_badges_page.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Achievement page is reachable and reacts to manual memorization', (t) async {
    await boot(t);
    final session = Session.of(t.element(find.byType(Scaffold).first));
    await t.tap(find.byKey(const ValueKey('navigation-4')));
    await t.pumpAndSettle();
    final entry = find.byKey(const Key('open-achievements'));
    await t.ensureVisible(entry);
    await t.tap(entry);
    await t.pumpAndSettle();
    expect(find.byType(AchievementBadgesPage), findsOneWidget);
    expect(find.byKey(const Key('achievement-count')), findsOneWidget);
    expect(find.text('0 / 8'), findsOneWidget);

    await session.store.mark('1:1', 'done');
    await t.pumpAndSettle();
    expect(find.text('1 / 8'), findsOneWidget);
    final first = find.byKey(const ValueKey('badge-first-ayah'));
    expect(first, findsOneWidget);
    expect(
      find.descendant(of: first, matching: find.text('Langkah Pertama')),
      findsOneWidget,
    );
    await session.store.mark('1:1', 'none');
    await t.pumpAndSettle();
    expect(find.text('0 / 8'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Badge list scrolls at 320 px with enlarged text', (t) async {
    t.view.physicalSize = const Size(320, 720);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(t);
    await t.tap(find.byKey(const ValueKey('navigation-4')));
    await t.pumpAndSettle();
    final entry = find.byKey(const Key('open-achievements'));
    // The dashboard shortcut above pushes this entry below the lazy ListView
    // viewport at 320 px. Build it by scrolling before reading its element.
    await t.scrollUntilVisible(
      entry,
      180,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 25,
    );
    await t.pumpAndSettle();
    await t.tap(entry);
    await t.pumpAndSettle();
    expect(find.byType(AchievementBadgesPage), findsOneWidget);

    await t.scrollUntilVisible(
      find.byKey(const ValueKey('badge-seven-day-streak')),
      250,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 25,
    );
    await t.pumpAndSettle();
    expect(find.text('Konsisten 7 Hari'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
