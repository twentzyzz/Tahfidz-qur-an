import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:tahfidz_quran/services/app_store.dart';
import 'package:tahfidz_quran/services/practice_store.dart';
import 'package:tahfidz_quran/services/daily_memorization_plan.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late QuranRepository quran;
  late AppStore store;
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    store = AppStore(await SharedPreferences.getInstance());
    quran = QuranRepository();
    await quran.initialize();
  });
  tearDown(() => store.dispose());

  test('Daily goal selects unfinished verses and stays stable today', () async {
    final date = DateTime(2026, 12, 1);
    await store.changeDailyGoal(3, at: date);
    await store.mark('1:1', 'done', at: DateTime(2026, 11, 30));

    final plan = await DailyMemorizationPlanner.today(store, quran, now: date);
    expect(plan.goal, 3);
    expect(plan.refs, ['1:2', '1:3', '1:4']);
    final before = store.map('progress');

    await store.mark('1:2', 'done', at: date);
    final stillToday = await DailyMemorizationPlanner.today(
      store,
      quran,
      now: date,
    );
    expect(stillToday.refs, ['1:2', '1:3', '1:4']);
    expect(stillToday.completed(store.map('progress')), 1);
    expect(before['1:2'], isNull);

    final reloaded = AppStore(store.prefs);
    final persisted = await DailyMemorizationPlanner.today(
      reloaded,
      quran,
      now: date,
    );
    expect(persisted.refs, plan.refs);
    reloaded.dispose();

    final tomorrow = await DailyMemorizationPlanner.today(
      store,
      quran,
      now: DateTime(2026, 12, 2),
    );
    expect(tomorrow.refs, ['1:3', '1:4', '1:5']);
  });

  test('Surah selection regenerates only the plan, not progress', () async {
    final date = DateTime(2026, 12, 1);
    await store.mark('1:1', 'done', at: date);
    final original = store.map('progress');
    await DailyMemorizationPlanner.chooseSurah(store, quran, 114);
    final plan = await DailyMemorizationPlanner.today(store, quran, now: date);
    expect(plan.surah, 114);
    expect(plan.refs, ['114:1', '114:2', '114:3', '114:4', '114:5']);
    expect(store.map('progress'), original);
    expect(
      () => DailyMemorizationPlanner.chooseSurah(store, quran, 115),
      throwsRangeError,
    );
  });

  test('Completed chapter and changed goal are handled correctly', () async {
    final date = DateTime(2026, 12, 1);
    await store.changeDailyGoal(3, at: date);
    await DailyMemorizationPlanner.chooseSurah(store, quran, 114);
    for (var i = 1; i <= 6; i++) {
      await store.mark('114:$i', 'done', at: date);
    }
    final empty = await DailyMemorizationPlanner.today(
      store,
      quran,
      now: date,
    );
    expect(empty.refs, isEmpty);

    await DailyMemorizationPlanner.chooseSurah(store, quran, 1);
    final three = await DailyMemorizationPlanner.today(
      store,
      quran,
      now: date,
    );
    expect(three.refs.length, 3);
    await store.changeDailyGoal(5, at: date);
    final five = await DailyMemorizationPlanner.today(
      store,
      quran,
      now: date,
    );
    expect(five.refs.length, 5);
    expect(store.data['dailyMemorizationPlan']['goal'], 5);
  });
}
