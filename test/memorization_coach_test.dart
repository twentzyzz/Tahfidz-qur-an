import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/services/memorization_coach.dart';
import 'package:tahfidz_quran/services/quran_repository.dart';

void main() {
  final verses = [
    for (var n = 1; n <= 5; n++)
      Verse(1, n, 'بسم الله', '', const {}),
  ];

  test('due reviews precede self-rated repetition, learning and new verses', () {
    final progress = <String, dynamic>{
      '1:1': 'done',
      '1:2': 'learning',
      '1:4': 'done',
      '1:5': 'done',
    };
    final reviews = <String, dynamic>{
      '1:4': {'rating': 'again'},
      '1:5': {'rating': 'fluent'},
    };
    final results = MemorizationCoach.suggest(
      verses: verses,
      progress: progress,
      reviews: reviews,
      dueRefs: const ['1:1', '1:2', '99:99'],
      limit: 5,
    );
    expect(results.map((x) => x.verse.ref).toList(),
        ['1:1', '1:4', '1:2', '1:3', '1:5']);
    expect(results.map((x) => x.reason).toList(), [
      CoachReason.dueReview,
      CoachReason.needsRepetition,
      CoachReason.learning,
      CoachReason.newVerse,
      CoachReason.refresh,
    ]);
    expect(progress['1:2'], 'learning');
    expect(reviews['1:4']['rating'], 'again');
  });

  test('limits suggestions and does not count duplicates', () {
    final results = MemorizationCoach.suggest(
      verses: [verses.first, verses.first, ...verses.skip(1)],
      progress: const {},
      reviews: const {},
      dueRefs: const [],
    );
    expect(results.map((r) => r.verse.ref).toList(),
        ['1:1', '1:2', '1:3']);
    expect(results.every((r) => r.reason == CoachReason.newVerse), isTrue);
    expect(MemorizationCoach.suggest(
      verses: verses,
      progress: const {},
      reviews: const {},
      dueRefs: const [],
      limit: 0,
    ), isEmpty);
  });

  test('all memorized verses safely become optional refresh suggestions', () {
    final results = MemorizationCoach.suggest(
      verses: verses.take(2).toList(),
      progress: const {'1:1': 'done', '1:2': 'done'},
      reviews: const {'1:1': {'rating': 'fluent'}},
      dueRefs: const [],
    );
    expect(results.map((r) => r.reason),
        [CoachReason.refresh, CoachReason.refresh]);
  });

  test('uncalibrated speech and invalid review entries are not graded', () {
    final results = MemorizationCoach.suggest(
      verses: verses.take(2).toList(),
      progress: const {'1:1': 'done', '1:2': 'learning'},
      reviews: const {'1:1': 'invalid'},
      dueRefs: const ['1:2'],
    );
    expect(results.first.reason, CoachReason.learning);
    expect(results.last.reason, CoachReason.refresh);
  });
}
