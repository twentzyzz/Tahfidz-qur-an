import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/services/practice_store.dart';
import 'package:tahfidz_quran/features/tahfidz/daily_memorization_plan_page.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Daily plan displays stable verses and live memorization progress', (t) async {
    await boot(t);
    final ctx = t.element(find.byType(Scaffold).first);
    final session = Session.of(ctx);
    await session.store.changeDailyGoal(3);

    await t.tap(find.text('Mulai Menghafal'));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('open-daily-plan')));
    await t.pumpAndSettle();
    expect(find.byType(DailyMemorizationPlanPage), findsOneWidget);
    expect(find.text('Rencana hafalan harian'), findsOneWidget);
    expect(find.byKey(const Key('daily-plan-verse-1:1')), findsOneWidget);
    expect(find.byKey(const Key('daily-plan-verse-1:3')), findsOneWidget);
    expect(find.text('0 / 3 ayat sudah hafal'), findsOneWidget);

    await session.store.mark('1:1', 'done');
    await t.pumpAndSettle();
    expect(find.text('1 / 3 ayat sudah hafal'), findsOneWidget);
    expect(find.byKey(const Key('daily-plan-verse-1:1')), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
