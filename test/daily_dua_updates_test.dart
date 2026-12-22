import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/daily_dua_catalog.dart';
import 'package:tahfidz_quran/services/daily_dua_updates_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String example() =>
      File('content/daily_dua_updates_v1.json').readAsStringSync();

  Future<SharedPreferences> fresh() async {
    SharedPreferences.setMockInitialValues({});
    return SharedPreferences.getInstance();
  }

  test('A reviewed new dua arrives online and is searchable next to built-ins',
      () async {
    final prefs = await fresh();
    final service = DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => http.Response(example(), 200)),
    );
    expect(service.cached.items, isEmpty);
    final result = await service.refresh();
    expect(result.checkedOnline, isTrue);
    expect(result.revision, 1);
    expect(result.items.length, 1);
    expect(result.items.single.id, 'doa-nabi-yunus');
    expect(DailyDuaCatalog.items.length, 12);
    expect(
      DailyDuaCatalog.filter(
        query: 'yunus',
        extraItems: result.items,
      ).single.id,
      'doa-nabi-yunus',
    );
    expect(
      DailyDuaCatalog.filter(
        category: 'Al-Qur’an',
        extraItems: result.items,
      ).any((dua) => dua.id == 'doa-nabi-yunus'),
      isTrue,
    );
    // Does not change the bundled Quran or built-in dua records.
    expect(DailyDuaCatalog.find('doa-nabi-yunus'), isNull);
  });

  test('Last validated remote update survives app restarts and no Internet',
      () async {
    final prefs = await fresh();
    await DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => http.Response(example(), 200)),
    ).refresh();

    final offline = DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => throw const SocketException('offline')),
    );
    expect(offline.cached.items.single.id, 'doa-nabi-yunus');
    final result = await offline.refresh();
    expect(result.checkedOnline, isFalse);
    expect(result.items.single.id, 'doa-nabi-yunus');

    final store = AppStore(prefs);
    await store.toggleDailyDuaFavorite('doa-nabi-yunus');
    final again = AppStore(prefs);
    expect(again.map('dailyDuaFavorites')['doa-nabi-yunus'], true);
    expect(
      DailyDuaCatalog.filter(
        extraItems: offline.cached.items,
        favoriteIds: {'doa-nabi-yunus'},
        favoritesOnly: true,
      ).single.id,
      'doa-nabi-yunus',
    );
    store.dispose();
    again.dispose();
  });

  test('Bad HTTP, malformed JSON, invalid references and IDs never erase cache',
      () async {
    final prefs = await fresh();
    await DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => http.Response(example(), 200)),
    ).refresh();

    final baseline = jsonDecode(example()) as Map<String, dynamic>;
    Future<void> rejects(String payload) async {
      final result = await DailyDuaUpdatesService(
        prefs: prefs,
        client: MockClient((_) async => http.Response(payload, 200)),
      ).refresh();
      expect(result.checkedOnline, isFalse);
      expect(result.items.single.id, 'doa-nabi-yunus');
      expect(result.revision, 1);
    }

    await rejects('not JSON');
    await rejects(jsonEncode({...baseline, 'schemaVersion': 8}));
    await rejects(jsonEncode({...baseline, 'revision': 0}));
    final original = Map<String, dynamic>.from(
        (baseline['items'] as List).first as Map);
    await rejects(jsonEncode({
      ...baseline,
      'revision': 2,
      'items': [{...original, 'sourceUrl': 'https://evil.example/dua'}],
    }));
    await rejects(jsonEncode({
      ...baseline,
      'revision': 2,
      'items': [{...original, 'id': 'sebelum-makan'}],
    }));
    await rejects(jsonEncode({
      ...baseline,
      'revision': 2,
      'items': [{...original, 'arabic': 'not Arabic'}],
    }));
    await rejects(jsonEncode({...baseline, 'items': [original, original]}));
    await rejects(jsonEncode({...baseline, 'items': List.filled(51, original)}));
    await rejects(jsonEncode({...baseline, 'items': []}));
    final failedServer = await DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => http.Response('not found', 404)),
    ).refresh();
    expect(failedServer.items.single.id, 'doa-nabi-yunus');
  });

  test('A new revision replaces remote additions, but not the 12 built-ins',
      () async {
    final prefs = await fresh();
    final before = jsonDecode(example()) as Map<String, dynamic>;
    final initial = DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => http.Response(example(), 200)),
    );
    await initial.refresh();
    final entry = Map<String, dynamic>.from(
        (before['items'] as List).first as Map);
    final v2 = jsonEncode({
      ...before,
      'revision': 2,
      'items': [{...entry, 'title': 'Doa Nabi Yunus (revisi terverifikasi)'}],
    });
    final updated = await DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => http.Response(v2, 200)),
    ).refresh();
    expect(updated.checkedOnline, isTrue);
    expect(updated.items.single.title, contains('revisi'));
    final rolledBack = await DailyDuaUpdatesService(
      prefs: prefs,
      client: MockClient((_) async => http.Response(example(), 200)),
    ).refresh();
    expect(rolledBack.items.single.title, contains('revisi'));
    expect(rolledBack.checkedOnline, isFalse);
    expect(DailyDuaCatalog.items.length, 12);
  });
}
