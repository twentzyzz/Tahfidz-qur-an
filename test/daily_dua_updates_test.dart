import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/daily_dua_updates.dart';

const _newDua = <String, dynamic>{
  'id': 'kelapangan-hati',
  'title': 'Memohon Kelapangan Hati',
  'titleEn': 'Seeking ease in the heart',
  'category': 'Al-Qur’an',
  'arabic': 'رَبِّ اشْرَحْ لِي صَدْرِي',
  'latin': 'Rabbisyrah li sadri',
  'meaning': 'Wahai Tuhanku, lapangkanlah dadaku.',
  'meaningEn': 'My Lord, expand my chest for me.',
  'source': 'QS. Taha 20:25 (petikan ayat)',
  'sourceUrl': 'https://quran.com/20/25',
};
String _document(List<Object?> items, {bool reviewed = true}) =>
    jsonEncode({'schema': 1, 'reviewed': reviewed, 'items': items});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Valid reviewed supplement updates offline cache and keeps bundled data',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs);
    final responseText = _document([_newDua]);
    final client = MockClient((_) async => http.Response.bytes(utf8.encode(responseText), 200));
    final updates = DailyDuaUpdates(store, client: client);
    expect(updates.available.length, 12);
    expect(await updates.refresh(), isTrue);
    expect(updates.available.length, 13);
    expect(updates.available.last.id, 'kelapangan-hati');
    expect(await updates.refresh(), isFalse); // same document
    final afterRestart = DailyDuaUpdates(AppStore(prefs), client: client);
    expect(afterRestart.available.length, 13);
    afterRestart.dispose();
    updates.dispose();
    client.close();
    store.dispose();
  });

  test('Offline response preserves last valid cached update', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(await SharedPreferences.getInstance());
    final online = DailyDuaUpdates(store,
        client: MockClient((_) async => http.Response.bytes(utf8.encode(_document([_newDua])), 200)));
    expect(await online.refresh(), isTrue);
    final offline = DailyDuaUpdates(store,
        client: MockClient((_) async => http.Response('No network', 503)));
    expect(await offline.refresh(), isFalse);
    expect(offline.available.length, 13);
    online.dispose();
    offline.dispose();
    store.dispose();
  });

  test('Reject unreviewed entries, duplicates, spoofed sources and overrides', () {
    final sourceSpoof = {..._newDua, 'sourceUrl': 'https://quran.com.evil.test/20/25'};
    final bundledOverride = {..._newDua, 'id': 'sebelum-tidur'};
    final invalidArabic = {..._newDua, 'arabic': 'hello'};
    for (final document in [
      _document([_newDua], reviewed: false),
      _document([_newDua, _newDua]),
      _document([sourceSpoof]),
      _document([bundledOverride]),
      _document([invalidArabic]),
      _document(List.filled(101, _newDua)),
      '{}',
    ]) {
      expect(() => DailyDuaUpdates.parseSupplement(document),
          throwsFormatException);
    }
  });

  test('Malformed update cannot erase an existing valid cache', () async {
    SharedPreferences.setMockInitialValues({});
    final store = AppStore(await SharedPreferences.getInstance());
    await store.set(
      DailyDuaUpdates.cacheKey,
      _document([_newDua]),
    );
    final client = MockClient((_) async => http.Response('{"schema":99}', 200));
    final updates = DailyDuaUpdates(store, client: client);
    expect(await updates.refresh(), isFalse);
    expect(updates.available.length, 13);
    updates.dispose();
    store.dispose();
  });
}
