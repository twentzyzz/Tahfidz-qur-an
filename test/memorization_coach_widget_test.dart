import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/offline_recitation/offline_recitation_page.dart';
import 'package:tahfidz_quran/features/tahfidz/memorization_coach_page.dart';
import 'package:tahfidz_quran/features/tahfidz/practice_page.dart';

import 'offline_recitation_test.dart' show FakeRecitationDevice;
import 'widget_test.dart' show boot;

void main() {
  testWidgets('Hafalan opens the coach and manual practice never auto-marks verses', (t) async {
    await boot(t);
    final session = Session.of(t.element(find.byType(Scaffold).first));
    await t.tap(find.byKey(const ValueKey('navigation-3')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('open-ai-coach')));
    await t.pumpAndSettle();
    expect(find.byType(MemorizationCoachPage), findsOneWidget);
    expect(find.byKey(const Key('coach-suggestion-1:1')), findsOneWidget);
    // Scroll the coach's own ListView, not the retained Hafalan tab behind it.
    final coachScroll = find.descendant(
      of: find.byType(MemorizationCoachPage),
      matching: find.byType(Scrollable),
    ).first;
    await t.scrollUntilVisible(
      find.text('Panduan untuk ayat ini'),
      180,
      scrollable: coachScroll,
      maxScrolls: 25,
    );
    await t.pumpAndSettle();
    expect(find.text('Panduan untuk ayat ini'), findsOneWidget);
    await t.scrollUntilVisible(
      find.byKey(const Key('coach-manual-practice')),
      190,
      scrollable: coachScroll,
      maxScrolls: 35,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('coach-manual-practice')));
    await t.pumpAndSettle();
    expect(find.byType(PracticePage), findsOneWidget);
    expect(session.store.map('progress'), isEmpty);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Coach is scrollable at 320px and uses existing offline AI', (t) async {
    t.view.physicalSize = const Size(320, 720);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await boot(t);
    final session = Session.of(t.element(find.byType(Scaffold).first));
    Navigator.of(t.element(find.byType(Scaffold).first)).push(
      MaterialPageRoute<void>(
        builder: (_) => MemorizationCoachPage(
          recitationDevice: FakeRecitationDevice(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.byType(MemorizationCoachPage), findsOneWidget);
    final coachScroll = find.descendant(
      of: find.byType(MemorizationCoachPage),
      matching: find.byType(Scrollable),
    ).first;
    await t.scrollUntilVisible(
      find.byKey(const Key('coach-offline-recitation')),
      160,
      scrollable: coachScroll,
      maxScrolls: 45,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('coach-offline-recitation')));
    await t.pumpAndSettle();
    expect(find.byType(OfflineRecitationPage), findsOneWidget);
    expect(find.textContaining('Transkrip model'), findsNothing);
    expect(session.store.data['offlineRecitationSessions'], isNull);
    expect(session.store.map('progress'), isEmpty);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
