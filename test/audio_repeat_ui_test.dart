import 'package:flutter/material.dart' hide RepeatMode;
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/session.dart';
import 'package:tahfidz_quran/services/player_controller.dart';
import 'package:tahfidz_quran/widgets/audio_repeat_settings.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Custom repetitions validate, save, and restore verse mode',
      (tester) async {
    await boot(tester);
    final root = tester.element(find.byType(Scaffold).first);
    final session = Session.of(root);
    Navigator.of(root).push(MaterialPageRoute<void>(
      builder: (_) => const Scaffold(
        body: SafeArea(child: Center(child: AudioRepeatButton())),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('repeat-settings-button')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('repeat-count-input')), '0');
    await tester.tap(find.byKey(const Key('save-repeat-settings')));
    await tester.pumpAndSettle();
    expect(find.text('Masukkan angka 1 sampai 20.'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('repeat-count-input')), '7');
    await tester.tap(find.byKey(const Key('repeat-mode-dropdown')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Setiap ayat dulu').last);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('save-repeat-settings')));
    await tester.pumpAndSettle();

    expect(audioRepeatCount(session.store), 7);
    expect(audioRepeatMode(session.store), RepeatMode.verse);
    expect(find.textContaining('Ulangi 7×'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
