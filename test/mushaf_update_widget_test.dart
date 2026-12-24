import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tahfidz_quran/features/settings/update_check_page.dart';
import 'package:tahfidz_quran/l10n/app_strings.dart';
import 'package:tahfidz_quran/services/mushaf_update_service.dart';

void main() {
  testWidgets('Shows no-release state correctly without a GitHub release',
      (tester) async {
    tester.view.physicalSize = const Size(320, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final client = MockClient((_) async => http.Response('Not Found', 404));
    final service = MushafUpdateService(
      client: client,
      installedVersion: () async => const InstalledMushafVersion('1.1.0', 2),
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: UpdateCheckPage(service: service),
    ));
    expect(find.byKey(const Key('mushaf-check-update')), findsOneWidget);
    await tester.tap(find.byKey(const Key('mushaf-check-update')));
    // Mock HTTP uses an async stream; drain it outside the fake clock.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    // Result cards can be below the fold and ListView builds them lazily.
    await tester.scrollUntilVisible(
      find.byKey(const Key('mushaf-update-status')),
      150,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 10,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('Belum ada rilis resmi'), findsOneWidget);
    expect(find.textContaining('1.1.0 (2)'), findsOneWidget);
    expect(find.byKey(const Key('mushaf-open-release')), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
    client.close();
  });

  testWidgets('New release offers an official link without installing',
      (tester) async {
    final payload = jsonEncode({
      'draft': false,
      'prerelease': false,
      'tag_name': 'v1.2.0',
      'assets': [
        {'name': 'Mushaf-arm64.apk', 'state': 'uploaded'},
      ],
    });
    final client = MockClient((_) async =>
        http.Response.bytes(utf8.encode(payload), 200));
    final service = MushafUpdateService(
      client: client,
      installedVersion: () async => const InstalledMushafVersion('1.1.0', 2),
    );
    await tester.pumpWidget(MaterialApp(
      locale: const Locale('id'),
      supportedLocales: const [Locale('id'), Locale('en')],
      localizationsDelegates: const [
        AppStrings.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: UpdateCheckPage(service: service),
    ));
    await tester.tap(find.byKey(const Key('mushaf-check-update')));
    // Mock HTTP uses an async stream; drain it outside the fake clock.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('mushaf-update-status')),
      150,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 10,
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('lebih baru tersedia'), findsOneWidget);
    expect(find.byKey(const Key('mushaf-open-release')), findsOneWidget);
    expect(find.byKey(const Key('mushaf-official-release-url')),
        findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
    client.close();
  });
}
