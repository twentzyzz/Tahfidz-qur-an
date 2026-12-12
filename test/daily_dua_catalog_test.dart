import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/daily_dua_catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('All daily duas have unique IDs, readable content and traceable sources',
      () {
    final items = DailyDuaCatalog.items;
    expect(items.length, 12);
    expect(items.map((dua) => dua.id).toSet().length, items.length);
    for (final dua in items) {
      expect(dua.id, isNotEmpty);
      expect(dua.title, isNotEmpty);
      expect(dua.arabic, isNotEmpty);
      expect(dua.latin, isNotEmpty);
      expect(dua.meaning, isNotEmpty);
      expect(dua.source, isNotEmpty);
      expect(
        dua.sourceUrl.startsWith('https://sunnah.com/') ||
            dua.sourceUrl.startsWith('https://quran.com/'),
        isTrue,
        reason: dua.title,
      );
      expect(DailyDuaCatalog.categories, contains(dua.category));
      expect(DailyDuaCatalog.find(dua.id), same(dua));
    }
    expect(DailyDuaCatalog.find('missing-id'), isNull);
  });

  test('Search works across Indonesian, romanization and Arabic without marks',
      () {
    expect(DailyDuaCatalog.filter(query: 'makan').length, 2);
    // Also matches the leaving-home invocation beginning with Bismillah.
    expect(DailyDuaCatalog.filter(query: 'bismillah').length, 3);
    expect(DailyDuaCatalog.filter(query: 'amūtu').single.id, 'sebelum-tidur');
    expect(DailyDuaCatalog.filter(query: 'غفرانك').single.id,
        'keluar-kamar-mandi');
    expect(DailyDuaCatalog.filter(query: 'ilmu').single.id, 'menambah-ilmu');
    expect(DailyDuaCatalog.filter(category: 'Keluarga').length, 2);
    expect(
      DailyDuaCatalog.filter(
        favoritesOnly: true,
        favoriteIds: {'bangun-tidur'},
      ).single.id,
      'bangun-tidur',
    );
  });

  test('Favorite dua persists locally and can be removed', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final store = AppStore(prefs);
    await store.toggleDailyDuaFavorite('sebelum-tidur');
    expect(store.map('dailyDuaFavorites')['sebelum-tidur'], true);
    final restored = AppStore(prefs);
    expect(restored.map('dailyDuaFavorites')['sebelum-tidur'], true);
    await restored.toggleDailyDuaFavorite('sebelum-tidur');
    final reloaded = AppStore(prefs);
    expect(reloaded.map('dailyDuaFavorites').containsKey('sebelum-tidur'),
        isFalse);
    store.dispose();
    restored.dispose();
    reloaded.dispose();
  });
}
