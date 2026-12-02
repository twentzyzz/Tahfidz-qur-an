import 'app_store.dart';
import 'practice_store.dart';
import 'quran_repository.dart';

/// A read-only milestone. Only manually marked memorization and recorded
/// activity are used; no microphone or AI score is interpreted as proof.
class MemorizationBadge {
  const MemorizationBadge({
    required this.id,
    required this.titleId,
    required this.titleEn,
    required this.descriptionId,
    required this.descriptionEn,
    required this.current,
    required this.target,
  });

  final String id, titleId, titleEn, descriptionId, descriptionEn;
  final int current, target;

  bool get unlocked => current >= target;
  double get fraction => (current / target).clamp(0.0, 1.0);
}

/// Computed afresh from existing on-device records. No new persistence
/// schema, network calls, or changes to memorization/review state.
class MemorizationAchievements {
  MemorizationAchievements(
    AppStore store,
    List<Chapter> chapters, {
    DateTime? now,
  }) : badges = _build(store, chapters, now ?? DateTime.now());

  final List<MemorizationBadge> badges;

  int get unlockedCount => badges.where((badge) => badge.unlocked).length;

  MemorizationBadge byId(String id) =>
      badges.firstWhere((badge) => badge.id == id);

  static List<MemorizationBadge> _build(
    AppStore store,
    List<Chapter> chapters,
    DateTime now,
  ) {
    final chapterCounts = {for (final c in chapters) c.number: c.count};
    final doneBySurah = <int, Set<int>>{};
    for (final entry in store.map('progress').entries) {
      if (entry.value != 'done') continue;
      final parts = entry.key.split(':');
      if (parts.length != 2) continue;
      final surah = int.tryParse(parts[0]);
      final ayah = int.tryParse(parts[1]);
      if (surah == null || ayah == null ||
          ayah < 1 || ayah > (chapterCounts[surah] ?? 0)) {
        continue;
      }
      doneBySurah.putIfAbsent(surah, () => <int>{}).add(ayah);
    }

    final memorized = doneBySurah.values.fold<int>(
      0, (sum, verses) => sum + verses.length,
    );
    final completedSurahs = chapters.where(
      (c) => (doneBySurah[c.number]?.length ?? 0) == c.count && c.count > 0,
    ).length;

    // A goal-only calendar entry isn't evidence of activity. Legacy
    // history is included via PracticeStore.dailyRecords, deduplicated per day.
    final today = DateTime.utc(now.year, now.month, now.day);
    final days = <int>{};
    for (final entry in store.dailyRecords.entries) {
      final date = DateTime.tryParse(entry.key);
      final value = entry.value;
      if (date == null ||
          practiceDate(date) != entry.key ||
          value is! Map ||
          value['refs'] is! List ||
          (value['refs'] as List).whereType<String>().isEmpty) {
        continue;
      }
      final utcDate = DateTime.utc(date.year, date.month, date.day);
      if (utcDate.isAfter(today)) continue;
      days.add(utcDate.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay);
    }

    final ordered = days.toList()..sort();
    var longestStreak = 0;
    var consecutive = 0;
    int? previous;
    for (final day in ordered) {
      consecutive = previous != null && day == previous + 1
          ? consecutive + 1
          : 1;
      if (consecutive > longestStreak) longestStreak = consecutive;
      previous = day;
    }

    return [
      MemorizationBadge(
        id: 'first-ayah',
        titleId: 'Langkah Pertama',
        titleEn: 'First Step',
        descriptionId: 'Tandai 1 ayat sebagai sudah hafal.',
        descriptionEn: 'Mark 1 verse as memorized.',
        current: memorized,
        target: 1,
      ),
      MemorizationBadge(
        id: 'ten-ayahs',
        titleId: '10 Ayat Hafal',
        titleEn: '10 Memorized Verses',
        descriptionId: 'Capai 10 ayat yang saat ini berstatus sudah hafal.',
        descriptionEn: 'Reach 10 verses currently marked memorized.',
        current: memorized,
        target: 10,
      ),
      MemorizationBadge(
        id: 'fifty-ayahs',
        titleId: '50 Ayat Hafal',
        titleEn: '50 Memorized Verses',
        descriptionId: 'Capai 50 ayat yang saat ini berstatus sudah hafal.',
        descriptionEn: 'Reach 50 verses currently marked memorized.',
        current: memorized,
        target: 50,
      ),
      MemorizationBadge(
        id: 'hundred-ayahs',
        titleId: '100 Ayat Hafal',
        titleEn: '100 Memorized Verses',
        descriptionId: 'Capai 100 ayat yang saat ini berstatus sudah hafal.',
        descriptionEn: 'Reach 100 verses currently marked memorized.',
        current: memorized,
        target: 100,
      ),
      MemorizationBadge(
        id: 'one-surah',
        titleId: 'Satu Surah Selesai',
        titleEn: 'One Chapter Completed',
        descriptionId: 'Tandai semua ayat dalam 1 surah sebagai sudah hafal.',
        descriptionEn: 'Mark every verse in a chapter as memorized.',
        current: completedSurahs,
        target: 1,
      ),
      MemorizationBadge(
        id: 'three-surahs',
        titleId: 'Tiga Surah Selesai',
        titleEn: 'Three Chapters Completed',
        descriptionId: 'Selesaikan hafalan 3 surah.',
        descriptionEn: 'Complete memorization of 3 chapters.',
        current: completedSurahs,
        target: 3,
      ),
      MemorizationBadge(
        id: 'three-day-streak',
        titleId: 'Konsisten 3 Hari',
        titleEn: '3-Day Consistency',
        descriptionId: 'Pernah menandai hafalan pada 3 hari berturut-turut.',
        descriptionEn: 'Record memorization on 3 consecutive days.',
        current: longestStreak,
        target: 3,
      ),
      MemorizationBadge(
        id: 'seven-day-streak',
        titleId: 'Konsisten 7 Hari',
        titleEn: '7-Day Consistency',
        descriptionId: 'Pernah menandai hafalan pada 7 hari berturut-turut.',
        descriptionEn: 'Record memorization on 7 consecutive days.',
        current: longestStreak,
        target: 7,
      ),
    ];
  }
}
