import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/features/progress/memorization_dashboard_page.dart';
import 'package:tahfidz_quran/features/tahfidz/daily_memorization_plan_page.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('dashboard opens from Progress and responds to local status changes', (t) async {
    await boot(t);
    final session = Session.of(t.element(find.byType(Scaffold).first));

    await t.tap(find.byKey(const ValueKey('navigation-4')));
    await t.pumpAndSettle();
    final entry = find.byKey(const Key('open-memorization-dashboard'));
    await t.ensureVisible(entry);
    await t.tap(entry);
    await t.pumpAndSettle();

    expect(find.byType(MemorizationDashboardPage), findsOneWidget);
    expect(find.byKey(const Key('dashboard-memorized')), findsOneWidget);
    expect(find.text('0 / 6236 ayat sudah hafal'), findsOneWidget);

    await session.store.mark('1:1', 'done');
    await t.pumpAndSettle();
    expect(find.text('1 / 6236 ayat sudah hafal'), findsOneWidget);

    await session.store.mark('1:1', 'none');
    await t.pumpAndSettle();
    expect(find.text('0 / 6236 ayat sudah hafal'), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('dashboard remains usable on small screens with large text', (t) async {
    t.view.physicalSize = const Size(320, 720);
    t.view.devicePixelRatio = 1;
    t.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

    await boot(t);
    await t.tap(find.byKey(const ValueKey('navigation-4')));
    await t.pumpAndSettle();
    final entry = find.byKey(const Key('open-memorization-dashboard'));
    await Scrollable.ensureVisible(
      t.element(entry),
      alignment: 0.35,
      duration: Duration.zero,
    );
    await t.pumpAndSettle();
    await t.tap(entry);
    await t.pumpAndSettle();

    expect(find.byType(MemorizationDashboardPage), findsOneWidget);
    expect(find.byKey(const Key('dashboard-memorized')), findsOneWidget);
    expect(t.takeException(), isNull);

    await t.scrollUntilVisible(
      find.byKey(const Key('dashboard-open-daily-plan')),
      200,
      scrollable: find.byType(Scrollable).last,
      maxScrolls: 20,
    );
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('dashboard-open-daily-plan')));
    await t.pumpAndSettle();
    expect(find.byType(DailyMemorizationPlanPage), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
