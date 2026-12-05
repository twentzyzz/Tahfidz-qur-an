import 'quran_repository.dart';

/// An explainable practice suggestion, not an AI judgment of recitation.
enum CoachReason { dueReview, needsRepetition, learning, newVerse, refresh }

class CoachSuggestion {
  const CoachSuggestion(this.verse, this.reason);
  final Verse verse;
  final CoachReason reason;
}

/// Read-only priorities from locally recorded progress and self-assessments.
///
/// The speech recognizer does not provide calibrated correctness scores; this
/// planner must never infer pronunciation, tajwid, or fluency from a transcript.
class MemorizationCoach {
  static List<CoachSuggestion> suggest({
    required List<Verse> verses,
    required Map<String, dynamic> progress,
    required Map<String, dynamic> reviews,
    required Iterable<String> dueRefs,
    int limit = 3,
  }) {
    if (limit <= 0 || verses.isEmpty) return const [];
    final due = dueRefs.toSet();
    final buckets = <CoachReason, List<CoachSuggestion>>{
      for (final reason in CoachReason.values) reason: [],
    };
    final seen = <String>{};
    for (final verse in verses) {
      if (verse.number < 1 || !seen.add(verse.ref)) continue;
      final status = progress[verse.ref];
      final review = reviews[verse.ref];
      final rating = review is Map ? review['rating'] : null;
      final reason = switch (status) {
        'done' when due.contains(verse.ref) => CoachReason.dueReview,
        'done' when rating == 'again' || rating == 'help' =>
          CoachReason.needsRepetition,
        'done' => CoachReason.refresh,
        'learning' => CoachReason.learning,
        _ => CoachReason.newVerse,
      };
      buckets[reason]!.add(CoachSuggestion(verse, reason));
    }
    final ordered = <CoachSuggestion>[];
    for (final reason in CoachReason.values) {
      ordered.addAll(buckets[reason]!);
      if (ordered.length >= limit) break;
    }
    return List<CoachSuggestion>.unmodifiable(ordered.take(limit));
  }
}
