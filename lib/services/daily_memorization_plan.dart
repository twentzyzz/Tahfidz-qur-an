import 'app_store.dart';
import 'practice_store.dart';
import 'quran_repository.dart';

/// A suggested practice list; planning never changes memorization progress.
class DailyMemorizationPlan {
  DailyMemorizationPlan({
    required this.date,
    required this.surah,
    required this.goal,
    required List<String> refs,
  }) : refs = List<String>.unmodifiable(refs);

  final String date;
  final int surah, goal;
  final List<String> refs;

  int completed(Map<String, dynamic> progress) =>
      refs.where((ref) => progress[ref] == 'done').length;
}

/// Keeps today's verses stable; unfinished verses can reappear tomorrow.
class DailyMemorizationPlanner {
  static const planKey = 'dailyMemorizationPlan';
  static const surahKey = 'dailyPlanSurah';
  static const validGoals = [1, 3, 5, 10, 20];

  static Future<DailyMemorizationPlan> today(
    AppStore store,
    QuranRepository quran, {
    DateTime? now,
  }) async {
    final date = practiceDate(now ?? DateTime.now());
    final requested = store.get<int>(surahKey, 1);
    final surah = requested >= 1 && requested <= quran.chapters.length
        ? requested
        : 1;
    final requestedGoal = store.get<int>('goal', 5);
    final goal = validGoals.contains(requestedGoal) ? requestedGoal : 5;
    final count = quran.chapters[surah - 1].count;

    final cached = store.data[planKey];
    if (cached is Map &&
        cached['date'] == date &&
        cached['surah'] == surah &&
        cached['goal'] == goal &&
        cached['refs'] is List) {
      final refs = cached['refs'] as List;
      final numbers = refs.map((ref) {
        if (ref is! String) return -1;
        final parts = ref.split(':');
        if (parts.length != 2 || parts[0] != '$surah') return -1;
        return int.tryParse(parts[1]) ?? -1;
      }).toList();
      if (refs.length <= goal &&
          numbers.every((n) => n >= 1 && n <= count) &&
          numbers.toSet().length == numbers.length) {
        return DailyMemorizationPlan(
          date: date,
          surah: surah,
          goal: goal,
          refs: refs.cast<String>(),
        );
      }
    }

    final progress = store.map('progress');
    final refs = <String>[];
    for (var verse = 1; verse <= count && refs.length < goal; verse++) {
      final ref = '$surah:$verse';
      if (progress[ref] != 'done') refs.add(ref);
    }
    final plan = DailyMemorizationPlan(
      date: date,
      surah: surah,
      goal: goal,
      refs: refs,
    );
    await store.update((next) {
      next[planKey] = {
        'date': date,
        'surah': surah,
        'goal': goal,
        'refs': List<String>.from(refs),
      };
    });
    return plan;
  }

  static Future<void> chooseSurah(
    AppStore store,
    QuranRepository quran,
    int surah,
  ) {
    if (surah < 1 || surah > quran.chapters.length) {
      throw RangeError.range(surah, 1, quran.chapters.length, 'surah');
    }
    return store.update((next) {
      next[surahKey] = surah;
      next.remove(planKey);
    });
  }
}
