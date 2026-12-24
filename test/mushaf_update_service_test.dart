import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:tahfidz_quran/services/mushaf_update_service.dart';

const installed = InstalledMushafVersion('1.1.0', 2);
Future<InstalledMushafVersion?> version() async => installed;

String release({
  String tag = 'v1.2.0',
  bool draft = false,
  bool prerelease = false,
  List<String> assets = const ['Mushaf-arm64.apk'],
}) =>
    jsonEncode({
      'tag_name': tag,
      'draft': draft,
      'prerelease': prerelease,
      'assets': [
        for (final name in assets) {'name': name, 'state': 'uploaded'},
      ],
    });

MushafUpdateService serviceWith(http.Client client) =>
    MushafUpdateService(client: client, installedVersion: version);

void main() {
  test('Compare semantic versions; do not assume a new build is a new release', () {
    expect(MushafUpdateService.isNewer('1.1.0', 'v1.2.0'), isTrue);
    expect(MushafUpdateService.isNewer('1.1.0', 'v1.0.9'), isFalse);
    expect(MushafUpdateService.isNewer('1.1.0', 'v1.1.0'), isFalse);
    expect(MushafUpdateService.isNewer('1.1.0+2', 'v1.1.0+3'), isTrue);
    expect(MushafUpdateService.isNewer('1.1.0+2', 'v1.1.0'), isFalse);
    expect(MushafUpdateService.parseVersion('v1.2.0-rc.1'), isNull);
    expect(MushafUpdateService.parseVersion('not-a-version'), isNull);
  });

  test('No published release reports noRelease instead of false update', () async {
    final client = MockClient((request) async {
      expect(request.url, MushafUpdateService.releaseApi);
      return http.Response('Not Found', 404);
    });
    final service = serviceWith(client);
    final result = await service.check();
    expect(result.status, UpdateCheckStatus.noRelease);
    expect(result.current?.code, 2);
    service.dispose();
    client.close();
  });

  test('New official APK release is announced, not silently installed', () async {
    final client = MockClient((_) async =>
        http.Response.bytes(utf8.encode(release()), 200));
    final service = serviceWith(client);
    final result = await service.check();
    expect(result.status, UpdateCheckStatus.available);
    expect(result.latest, 'v1.2.0');
    service.dispose();
    client.close();
  });

  test('Source-only, draft and prerelease are not offered as updates', () async {
    for (final document in [
      release(assets: []),
      release(assets: ['README.md']),
      release(tag: 'v1.2.0', draft: true),
      release(tag: 'v1.2.0', prerelease: true),
    ]) {
      final client = MockClient((_) async =>
          http.Response.bytes(utf8.encode(document), 200));
      final result = await serviceWith(client).check();
      expect(
        result.status == UpdateCheckStatus.noRelease ||
            result.status == UpdateCheckStatus.unavailable,
        isTrue,
      );
      client.close();
    }
  });

  test('Bad metadata and network failures do not claim updates', () async {
    for (final response in [
      http.Response('rate limited', 403),
      http.Response('invalid json', 200),
      http.Response.bytes(utf8.encode(release(tag: 'v1.2.0-beta')), 200),
      http.Response.bytes(utf8.encode(release(tag: 'v1.0.0')), 200),
    ]) {
      final client = MockClient((_) async => response);
      final result = await serviceWith(client).check();
      expect(result.status, isNot(UpdateCheckStatus.available));
      client.close();
    }
  });

  test('Without Android package info, report unsupported and do not make calls',
      () async {
    final client = MockClient((_) async {
      fail('No network request expected without an Android app version');
    });
    final service = MushafUpdateService(
      client: client,
      installedVersion: () async => null,
    );
    expect((await service.check()).status, UpdateCheckStatus.unsupported);
    service.dispose();
    client.close();
  });
}
