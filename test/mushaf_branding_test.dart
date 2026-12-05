import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/app/app.dart';
import 'package:tahfidz_quran/widgets/mushaf_logo.dart';

import 'widget_test.dart' show boot;

void main() {
  testWidgets('Mushaf is the app name and visible branded header', (t) async {
    t.view.physicalSize = const Size(400, 820);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);

    await boot(t);
    expect(find.byType(TahfidzApp), findsOneWidget);
    expect(t.widget<MaterialApp>(find.byType(MaterialApp)).title, 'Mushaf');
    expect(find.text('Mushaf'), findsOneWidget);
    expect(find.byType(MushafLogo), findsOneWidget);
    expect(t.takeException(), isNull);
    await t.pumpWidget(const SizedBox());
  });

  testWidgets('Concept B mark renders without overflow at tiny icon size', (t) async {
    await t.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: Center(child: MushafLogo(size: 38))),
      ),
    );
    expect(t.getSize(find.byType(MushafLogo)), const Size(38, 38));
    expect(t.takeException(), isNull);
  });

  test('Android label, launcher, and splash reference new identity', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    final adaptive = File(
      'android/app/src/main/res/drawable-anydpi-v26/mushaf_launcher_icon.xml',
    ).readAsStringSync();
    final native = File(
      'android/app/src/main/res/drawable/mushaf_mark.xml',
    ).readAsStringSync();
    final splash = File(
      'android/app/src/main/res/values-v31/styles.xml',
    ).readAsStringSync();

    expect(manifest, contains('android:label="Mushaf"'));
    expect(manifest, contains('@drawable/mushaf_launcher_icon'));
    expect(adaptive, contains('@drawable/mushaf_mark'));
    expect(native, contains('#F8F0DE'));
    expect(splash, contains('@drawable/mushaf_mark'));
    // Branding must not change the installed package ID or user-data directory.
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('applicationId = "id.tahfidz.tahfidz_quran"'));
  });
}
