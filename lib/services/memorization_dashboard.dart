import 'dart:math' as math;

import 'app_store.dart';
import 'practice_store.dart';
import 'quran_repository.dart';

/// Ringkasan read-only dari data hafalan lokal. Status berasal dari penanda
/// pengguna, bukan hasil pemeriksaan bacaan atau skor AI.
class MemorizationDashboard {
  MemorizationDashboard(
    AppStore store,
    List<Chapter> chapters, {
    DateTime? now,
  }) {
    final current = now ?? DateTime.now();
    final today = DateTime(current.year, current.month, current.day);
    final chapterByNumber = {for (final chapter in chapters) chapter.number: chapter};
    totalVerses = chapters.fold<int>(0, (sum, chapter) => sum + chapter.count);

    bool validRef(String ref) {
      final parts = ref.split(':');
      if (parts.length != 2) return false;
      final surah = int.tryParse(parts[0]);
      final verse = int.tryParse(parts[1]);
      if (surah == null || verse == null) return false;
      final chapter = chapterByNumber[surah];
      return chapter != null &&
          verse >= 1 &&
          verse <= chapter.count &&
          ref == '$surah:$verse';
    }

    final memorizedByChapter = <int, Set<int>>{};
    final learningByChapter = <int, Set<int>>{};
    final currentDone = <String>{};

    for (final entry in store.map('progress').entries) {
      if (!validRef(entry.key)) continue;
      final parts = entry.key.split(':');
      final surah = int.parse(parts[0]);
      final ayah = int.parse(parts[1]);
      if (entry.value == 'done') {
        currentDone.add(entry.key);
        memorizedByChapter.putIfAbsent(surah, () => <int>{}).add(ayah);
      } else if (entry.value == 'learning') {
        learningByChapter.putIfAbsent(surah, () => <int>{}).add(ayah);
      }
    }

    memorized = currentDone.length;
    learning = learningByChapter.values.fold<int>(0, (sum, refs) => sum + refs.length);
    due = store.dueReviews(today).where(currentDone.contains).length;
    completedSurahs = chapters.where(
      (chapter) =>
          chapter.count > 0 &&
          (memorizedByChapter[chapter.number]?.length ?? 0) == chapter.count,
    ).length;

    final configuredGoal = store.get<int>('goal', 5);
    dailyGoal = configuredGoal > 0 ? configuredGoal : 5;

    int dailyCount(DateTime day) {
      final refs = store.dailyRecord(day)['refs'];
      if (refs is! List) return 0;
      return refs.whereType<String>().where(validRef).toSet().length;
    }

    todayActivity = dailyCount(today);
    remainingToday = math.max(0, dailyGoal - todayActivity);
    weeklyActivity = List.generate(
      7,
      (i) => dailyCount(DateTime(today.year, today.month, today.day - 6 + i)),
    );
    activeDays = weeklyActivity.where((count) => count > 0).length;

    final summaries = <MemorizationSurahSummary>[];
    for (final chapter in chapters) {
      final done = memorizedByChapter[chapter.number]?.length ?? 0;
      final inProgress = learningByChapter[chapter.number]?.length ?? 0;
      if (done + inProgress == 0) continue;
      summaries.add(
        MemorizationSurahSummary(
          chapter: chapter,
          memorized: done,
          learning: inProgress,
        ),
      );
    }
    summaries.sort((a, b) {
      // Dahulukan surah yang masih dapat dilanjutkan.
      final aFinished = a.memorized == a.chapter.count;
      final bFinished = b.memorized == b.chapter.count;
      if (aFinished != bFinished) return aFinished ? 1 : -1;
      final byDone = b.memorized.compareTo(a.memorized);
      if (byDone != 0) return byDone;
      return a.chapter.number.compareTo(b.chapter.number);
    });
    surahProgress = List.unmodifiable(summaries);
  }

  late final int totalVerses;
  late final int memorized;
  late final int learning;
  late final int due;
  late final int completedSurahs;
  late final int dailyGoal;
  late final int todayActivity;
  late final int remainingToday;
  late final List<int> weeklyActivity;
  late final int activeDays;
  late final List<MemorizationSurahSummary> surahProgress;

  double get fraction => totalVerses == 0
      ? 0
      : (memorized / totalVerses).clamp(0.0, 1.0);

  double get dailyFraction =>
      (todayActivity / dailyGoal).clamp(0.0, 1.0);
}

class MemorizationSurahSummary {
  const MemorizationSurahSummary({
    required this.chapter,
    required this.memorized,
    required this.learning,
  });

  final Chapter chapter;
  final int memorized;
  final int learning;

  double get fraction => chapter.count == 0
      ? 0
      : (memorized / chapter.count).clamp(0.0, 1.0);
}
