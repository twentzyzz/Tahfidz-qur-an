import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/app/app.dart';
import 'package:tahfidz_quran/services/uthmani_text_repository.dart';

Future<void> boot(WidgetTester t) async {
  rootBundle.clear();
  SharedPreferences.setMockInitialValues({});
  // rootBundle.loadString on large assets can spawn an isolate. Flutter widget
  // tests run in fake async, so load and checksum the edition under real async
  // before rendering the app. Every widget-test entry point shares boot().
  await t.runAsync(() async => UthmaniTextRepository.shared());
  await t.pumpWidget(const TahfidzApp());
  for (
    var i = 0;
    i < 30 &&
        find.byType(NavigationBar).evaluate().isEmpty &&
        find.byKey(const Key('compact-bottom-navigation')).evaluate().isEmpty;
    i++
  ) {
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pump(const Duration(milliseconds: 50));
  }
  expect(
    find.byType(NavigationBar).evaluate().isNotEmpty ||
        find
            .byKey(const Key('compact-bottom-navigation'))
            .evaluate()
            .isNotEmpty,
    isTrue,
  );
  await t.pumpAndSettle();
}

void main() {
  testWidgets(
    'Bottom navigation, search, real verse reader, bookmark and progress',
    (t) async {
      await boot(t);
      await t.tap(find.text('Al-Qur’an').last);
      await t.pumpAndSettle();
      await t.enterText(find.byType(TextField).first, 'Al-Fatihah');
      await t.pumpAndSettle();
      await t.tap(find.widgetWithText(ListTile, 'Al-Fatihah'));
      await t.pumpAndSettle();
      await t.runAsync(() async {
        await Future<void>.delayed(const Duration(milliseconds: 100));
      });
      await t.pumpAndSettle();
      expect(
        find.byWidgetPredicate(
          (w) => w is SelectableText &&
              ((w.data ?? w.textSpan?.toPlainText() ?? '')
                  .contains('بِسۡمِ')),
        ),
        findsOneWidget,
      );
      await t.tap(find.byTooltip('Bookmark'));
      await t.pumpAndSettle();
      await t.tap(find.byTooltip('Detail ayat'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('Sudah hafal'),
        180,
        scrollable: find.descendant(
          of: find.byKey(const Key('mushaf-verse-detail-list')),
          matching: find.byType(Scrollable),
        ).first,
        maxScrolls: 20,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Sudah hafal'));
      await t.pumpAndSettle();
      Navigator.of(t.element(find.byType(BottomSheet))).pop();
      await t.pumpAndSettle();
      await t.tap(find.byType(BackButton));
      await t.pumpAndSettle();
      await t.tap(find.text('Progres').last);
      await t.pumpAndSettle();
      expect(find.text('1 / 6236 ayat sudah hafal'), findsOneWidget);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox());
    },
  );
  testWidgets('Language and dark theme controls persist on a narrow screen', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await boot(t);
    await t.tap(find.byTooltip('Pengaturan'));
    await t.pumpAndSettle();
    await t.tap(find.byType(DropdownButtonFormField<String>));
    await t.pumpAndSettle();
    await t.tap(find.text('English').last);
    await t.pumpAndSettle();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Dark theme'), findsOneWidget);
    // Center the exact control before tapping. A partially visible tile can
    // still have its center beyond the bottom edge on small screens.
    final darkThemeSwitch = find.widgetWithText(SwitchListTile, 'Dark theme');
    expect(darkThemeSwitch, findsOneWidget);
    // Instant scrolling avoids waiting for an unpumped animation in tests.
    await Scrollable.ensureVisible(
      t.element(darkThemeSwitch),
      alignment: 0.5,
      duration: Duration.zero,
    );
    await t.pumpAndSettle();
    await t.tap(darkThemeSwitch);
    await t.pumpAndSettle();
    expect(
      Theme.of(t.element(find.text('Settings'))).brightness,
      Brightness.dark,
    );
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
  testWidgets('Tahfidz hides Arabic and selecting qari persists', (t) async {
    await boot(t);
    await t.tap(find.text('Mulai Menghafal'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).first, 'Al-Fatihah');
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(ListTile, 'Al-Fatihah'));
    await t.pumpAndSettle();
    await t.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 100));
    });
    await t.pumpAndSettle();
    final arabic = find.byWidgetPredicate(
      (w) => w is SelectableText &&
              ((w.data ?? w.textSpan?.toPlainText() ?? '')
                  .contains('بِسۡمِ')),
    );
    expect(arabic, findsOneWidget);
    await t.tap(find.byTooltip('Sembunyikan / tampilkan Arab'));
    await t.pumpAndSettle();
    expect(arabic, findsNothing);
    await t.tap(find.byTooltip('Sembunyikan / tampilkan Arab'));
    await t.pumpAndSettle();
    expect(arabic, findsOneWidget);
    await t.tap(find.text('Pilih Qari'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField), 'Sudais');
    await t.pumpAndSettle();
    await t.tap(find.text('Abdurrahman As-Sudais'));
    await t.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('user.v2'), contains('"qari":"03"'));
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });
}
