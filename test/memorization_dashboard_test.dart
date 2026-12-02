import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/memorization_dashboard.dart';
import 'package:tahfidz_quran/services/practice_store.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppStore store;
  final chapters = [
    Chapter(1, 'Al-Fatihah', '', 7),
    Chapter(2, 'Al-Baqarah', '', 286),
    Chapter(3, 'Ali Imran', '', 200),
  ];
  final today = DateTime(2026, 12, 2);

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = AppStore(await SharedPreferences.getInstance());
  });
  tearDown(() => store.dispose());

  test('empty records show zero values and a usable daily goal', () {
    final dashboard = MemorizationDashboard(store, chapters, now: today);
    expect(dashboard.totalVerses, 493);
    expect(dashboard.memorized, 0);
    expect(dashboard.learning, 0);
    expect(dashboard.due, 0);
    expect(dashboard.completedSurahs, 0);
    expect(dashboard.fraction, 0);
    expect(dashboard.todayActivity, 0);
    expect(dashboard.remainingToday, 5);
    expect(dashboard.weeklyActivity, List.filled(7, 0));
    expect(dashboard.surahProgress, isEmpty);
  });

  test('filters invalid verse refs and only counts current status for totals', () async {
    await store.mark('1:1', 'done', at: DateTime(2026, 11, 30));
    await store.mark('2:1', 'done', at: today);
    await store.mark('2:1', 'done', at: today);
    await store.mark('1:2', 'learning', at: today);
    await store.mark('2:999', 'done', at: today);
    await store.mark('99:1', 'done', at: today);
    await store.mark('01:1', 'done', at: today);

    final dashboard = MemorizationDashboard(store, chapters, now: today);
    expect(dashboard.memorized, 2);
    expect(dashboard.learning, 1);
    expect(dashboard.due, 1); // Only the Nov 30 ayah is due today.
    expect(dashboard.todayActivity, 1);
    expect(dashboard.weeklyActivity, [0, 0, 0, 0, 1, 0, 1]);
    expect(dashboard.activeDays, 2);
    expect(dashboard.remainingToday, 4);
    expect(dashboard.surahProgress.first.chapter.number, 1);
    expect(dashboard.surahProgress.first.learning, 1);
  });

  test('surah completion changes with reset; recorded daily activity remains', () async {
    for (var i = 1; i <= 7; i++) {
      await store.mark('1:$i', 'done', at: today);
    }
    final complete = MemorizationDashboard(store, chapters, now: today);
    expect(complete.completedSurahs, 1);
    expect(complete.todayActivity, 7);
    expect(complete.remainingToday, 0);
    expect(complete.dailyFraction, 1);

    await store.mark('1:7', 'none', at: today);
    final reset = MemorizationDashboard(store, chapters, now: today);
    expect(reset.completedSurahs, 0);
    expect(reset.memorized, 6);
    expect(reset.todayActivity, 7);
    expect(reset.surahProgress.first.memorized, 6);
    expect(reset.surahProgress.first.fraction, closeTo(6 / 7, 0.0001));
  });

  test('month boundary and user goal changes are respected', () async {
    await store.changeDailyGoal(3, at: today);
    await store.mark('1:1', 'done', at: DateTime(2026, 11, 29));
    await store.mark('1:2', 'done', at: DateTime(2026, 12, 1));
    final dashboard = MemorizationDashboard(store, chapters, now: today);
    expect(dashboard.dailyGoal, 3);
    expect(dashboard.remainingToday, 3);
    expect(dashboard.weeklyActivity, [0, 0, 0, 1, 0, 1, 0]);
    expect(dashboard.activeDays, 2);
  });
}
