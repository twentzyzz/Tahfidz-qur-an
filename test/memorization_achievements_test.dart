import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/memorization_achievements.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';
import 'package:tahfidz_quran/services/practice_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppStore store;
  final now = DateTime(2026, 12, 2);
  final chapters = [
    Chapter(1, 'Al-Fatihah', '', 7),
    Chapter(113, 'Al-Falaq', '', 5),
    Chapter(114, 'An-Nas', '', 6),
  ];

  MemorizationAchievements summary([AppStore? source]) =>
      MemorizationAchievements(source ?? store, chapters, now: now);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = AppStore(await SharedPreferences.getInstance());
  });
  tearDown(() => store.dispose());

  test('All badges start locked with clean local data', () {
    final result = summary();
    expect(result.badges.length, 8);
    expect(result.unlockedCount, 0);
    expect(result.byId('first-ayah').fraction, 0);
    expect(result.byId('seven-day-streak').unlocked, false);
  });

  test('Unique currently memorized ayat unlock verse and surah milestones', () async {
    for (var verse = 1; verse <= 7; verse++) {
      await store.mark('1:$verse', 'done', at: now);
    }
    await store.mark('1:1', 'done', at: now);
    await store.mark('999:1', 'done', at: now);
    var result = summary();
    expect(result.byId('first-ayah').unlocked, true);
    expect(result.byId('ten-ayahs').current, 7);
    expect(result.byId('one-surah').unlocked, true);
    expect(result.byId('three-surahs').unlocked, false);

    await store.mark('114:1', 'done', at: now);
    await store.mark('114:2', 'done', at: now);
    await store.mark('114:3', 'done', at: now);
    result = summary();
    expect(result.byId('ten-ayahs').unlocked, true);
    expect(result.byId('one-surah').current, 1);

    await store.mark('1:7', 'none', at: now);
    result = summary();
    expect(result.byId('one-surah').unlocked, false);
    expect(result.byId('ten-ayahs').unlocked, false);
  });

  test('Completing three chapters only counts a full valid set', () async {
    for (final chapter in chapters) {
      for (var n = 1; n <= chapter.count; n++) {
        await store.mark('${chapter.number}:$n', 'done', at: now);
      }
    }
    final result = summary();
    expect(result.byId('three-surahs').current, 3);
    expect(result.byId('three-surahs').unlocked, true);
    expect(result.byId('ten-ayahs').unlocked, true);
    expect(result.byId('fifty-ayahs').unlocked, false);
  });

  test('Longest historical streak survives a break and excludes goal-only days', () async {
    await store.changeDailyGoal(1, at: DateTime(2026, 11, 10));
    for (var i = 0; i < 7; i++) {
      await store.mark('1:1', 'done', at: DateTime(2026, 11, 20 + i));
    }
    await store.mark('1:1', 'none', at: DateTime(2026, 11, 28));
    final result = summary();
    expect(result.byId('seven-day-streak').current, 7);
    expect(result.byId('seven-day-streak').unlocked, true);
    expect(result.byId('three-day-streak').unlocked, true);
    expect(result.byId('first-ayah').unlocked, false);
  });

  test('Legacy history is recognized; goal updates and future dates do not add activity', () async {
    final stored = {
      'history': [
        for (var day = 1; day <= 3; day++)
          {
            'ref': '1:1',
            'status': 'done',
            'time': '2026-12-0${day}T09:00:00',
          },
        {
          'ref': '1:1',
          'status': 'done',
          'time': '2026-12-10T09:00:00',
        },
      ],
      'goalHistory': {'2026-11-01': 5},
      'dailyRecords': {
        '2026-11-02': {'goal': 3, 'refs': <String>[]},
      },
    };
    await store.prefs.setString('user.v2', jsonEncode(stored));
    final loaded = AppStore(store.prefs);
    final result = summary(loaded);
    expect(result.byId('three-day-streak').current, 2); // Dec 3 is future.
    expect(result.byId('three-day-streak').unlocked, false);
    expect(result.byId('first-ayah').unlocked, false);
    loaded.dispose();
  });
}
