import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'app_store.dart';
import 'quiz_history_store.dart';
import 'flashcard_store.dart';

/// Versioned, self-contained backup of the user's local Tahfidz Quran data.
class BackupService {
  static const format = 'tahfidz-quran-backup';
  static const version = 1;
  static const maxBytes = 4 * 1024 * 1024;

  static String export(AppStore store, {DateTime? now}) {
    final data = jsonDecode(jsonEncode(store.data)) as Map<String, dynamic>;
    final checksum = sha256.convert(utf8.encode(jsonEncode(data))).toString();
    return const JsonEncoder.withIndent('  ').convert({
      'format': format,
      'version': version,
      'createdAt': (now ?? DateTime.now()).toUtc().toIso8601String(),
      'checksum': checksum,
      'data': data,
    });
  }

  static BackupPreview inspect(String text) {
    if (utf8.encode(text).length > maxBytes) {
      throw const FormatException('Backup terlalu besar (maksimum 4 MB).');
    }
    final decoded = jsonDecode(text);
    if (decoded is! Map<String, dynamic> ||
        decoded['format'] != format ||
        decoded['version'] != version ||
        decoded['createdAt'] is! String ||
        DateTime.tryParse(decoded['createdAt'] as String) == null ||
        decoded['checksum'] is! String ||
        decoded['data'] is! Map<String, dynamic>) {
      throw const FormatException('Format atau versi backup tidak didukung.');
    }
    final data = decoded['data'] as Map<String, dynamic>;
    final expected = sha256.convert(utf8.encode(jsonEncode(data))).toString();
    if (decoded['checksum'] != expected) {
      throw const FormatException('Isi backup tidak cocok dengan checksum.');
    }
    _validate(data);
    final progress = data['progress'] as Map? ?? {};
    final bookmarks = data['bookmarks'] as Map? ?? {};
    return BackupPreview(
      createdAt: DateTime.parse(decoded['createdAt'] as String),
      data: Map<String, dynamic>.from(data),
      memorized: progress.values.where((v) => v == 'done').length,
      learning: progress.values.where((v) => v == 'learning').length,
      bookmarks: bookmarks.length,
    );
  }

  /// Revalidate and detach preview data before queuing the durable write.
  /// A preview remains editable in memory, but a changed preview must never
  /// bypass import validation or mutate the in-memory store after restoration.
  static Future<void> restore(AppStore store, BackupPreview backup) async {
    final snapshot = jsonDecode(jsonEncode(backup.data)) as Map<String, dynamic>;
    _validate(snapshot);
    await store.update((next) {
      next
        ..clear()
        ..addAll(snapshot);
    });
  }

  static void _validate(Map<String, dynamic> data) {
    if (data.isEmpty) {
      throw const FormatException('Backup tidak berisi data pengguna.');
    }
    for (final key in [
      'progress', 'bookmarks', 'reviews', 'dailyRecords',
      'goalHistory', 'last', 'lastMemorization', 'prayers',
      'flashcardRatings',
    ]) {
      if (data[key] != null && data[key] is! Map) {
        throw FormatException('Data $key tidak valid.');
      }
    }
    for (final key in ['history', 'practiceSessions', 'quizHistory']) {
      if (data[key] != null && data[key] is! List) {
        throw FormatException('Data $key tidak valid.');
      }
    }
    const statuses = {'done', 'learning'};
    final progress = data['progress'] as Map? ?? {};
    for (final e in progress.entries) {
      if (e.key is! String || !_validRef(e.key as String) ||
          !statuses.contains(e.value)) {
        throw const FormatException('Data progres ayat tidak valid.');
      }
    }
    final bookmarks = data['bookmarks'] as Map? ?? {};
    for (final e in bookmarks.entries) {
      if (e.key is! String || !_validRef(e.key as String) ||
          e.value != true) {
        throw const FormatException('Data bookmark tidak valid.');
      }
    }
    final reviews = data['reviews'] as Map? ?? {};
    for (final e in reviews.entries) {
      if (e.key is! String || !_validRef(e.key as String) ||
          e.value is! Map || (e.value as Map)['due'] is! String ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}$')
              .hasMatch((e.value as Map)['due'] as String)) {
        throw const FormatException('Jadwal murajaah tidak valid.');
      }
    }
    if (data['goal'] != null &&
        (data['goal'] is! int ||
            ![1, 3, 5, 10, 20].contains(data['goal']))) {
      throw const FormatException('Target harian tidak valid.');
    }
    if (data['dark'] != null && data['dark'] is! bool) {
      throw const FormatException('Tema tidak valid.');
    }
    if (data['notifications'] != null && data['notifications'] is! bool) {
      throw const FormatException('Notifikasi salat tidak valid.');
    }
    if (data['reviewNotifications'] != null &&
        data['reviewNotifications'] is! bool) {
      throw const FormatException('Notifikasi murajaah tidak valid.');
    }
    if (data['reviewReminderHour'] != null &&
        (data['reviewReminderHour'] is! int ||
            (data['reviewReminderHour'] as int) < 0 ||
            (data['reviewReminderHour'] as int) > 23)) {
      throw const FormatException('Jam pengingat murajaah tidak valid.');
    }
    if (data['reviewReminderMinute'] != null &&
        (data['reviewReminderMinute'] is! int ||
            (data['reviewReminderMinute'] as int) < 0 ||
            (data['reviewReminderMinute'] as int) > 59)) {
      throw const FormatException('Menit pengingat murajaah tidak valid.');
    }
    if (data['language'] != null &&
        !['id', 'en'].contains(data['language'])) {
      throw const FormatException('Bahasa tidak valid.');
    }
    // Flashcard recall is separate from memorization progress. Check every
    // entry before restoring user-provided backup data.
    final flashcards = data['flashcardRatings'] as Map? ?? {};
    if (flashcards.length > 6236 ||
        flashcards.entries.any(
          (entry) => entry.key is! String ||
              !validFlashcardRef(entry.key as String) ||
              FlashcardRating.tryParse(entry.value) == null,
        )) {
      throw const FormatException('Data flashcard tidak valid.');
    }
    // The generated plan is a suggestion, but still needs safe backup input.
    final selectedSurah = data['dailyPlanSurah'];
    if (selectedSurah != null &&
        (selectedSurah is! int || selectedSurah < 1 || selectedSurah > 114)) {
      throw const FormatException('Surah target otomatis tidak valid.');
    }
    final dailyPlan = data['dailyMemorizationPlan'];
    if (dailyPlan != null) {
      if (dailyPlan is! Map ||
          dailyPlan['date'] is! String ||
          !RegExp(r'^\d{4}-\d{2}-\d{2}
    final quiz = data['quizHistory'] as List? ?? [];
    if (quiz.length > 200 ||
        quiz.any((item) => QuizAttempt.tryParse(item) == null) ||
        quiz.whereType<Map>().map((e) => e['id']).toSet().length != quiz.length) {
      throw const FormatException('Riwayat nilai kuis tidak valid.');
    }
    final history = data['history'] as List? ?? [];
    if (history.any((e) =>
        e is! Map ||
        e['ref'] is! String ||
        !_validRef(e['ref'] as String) ||
        e['status'] is! String ||
        !{'done', 'learning', 'none'}.contains(e['status']) ||
        e['time'] is! String)) {
      throw const FormatException('Riwayat hafalan tidak valid.');
    }
  }

  static bool _validRef(String ref) {
    final m = RegExp(r'^(\d{1,3}):(\d{1,3})$').firstMatch(ref);
    if (m == null) return false;
    final surah = int.parse(m.group(1)!);
    final ayah = int.parse(m.group(2)!);
    return surah >= 1 && surah <= 114 && ayah >= 1 && ayah <= 286;
  }
}

class BackupPreview {
  const BackupPreview({
    required this.createdAt,
    required this.data,
    required this.memorized,
    required this.learning,
    required this.bookmarks,
  });

  final DateTime createdAt;
  final Map<String, dynamic> data;
  final int memorized, learning, bookmarks;
}
).hasMatch(dailyPlan['date'] as String) ||
          dailyPlan['surah'] is! int ||
          (dailyPlan['surah'] as int) < 1 ||
          (dailyPlan['surah'] as int) > 114 ||
          dailyPlan['goal'] is! int ||
          ![1, 3, 5, 10, 20].contains(dailyPlan['goal']) ||
          dailyPlan['refs'] is! List) {
        throw const FormatException('Rencana hafalan harian tidak valid.');
      }
      final refs = dailyPlan['refs'] as List;
      final surah = dailyPlan['surah'] as int;
      if (refs.length > (dailyPlan['goal'] as int) ||
          refs.toSet().length != refs.length ||
          refs.any((ref) =>
              ref is! String ||
              !_validRef(ref) ||
              !ref.startsWith('$surah:'))) {
        throw const FormatException('Ayat target hafalan tidak valid.');
      }
    }
    // Backup data must never introduce malformed or duplicate quiz attempts.
    final quiz = data['quizHistory'] as List? ?? [];
    if (quiz.length > 200 ||
        quiz.any((item) => QuizAttempt.tryParse(item) == null) ||
        quiz.whereType<Map>().map((e) => e['id']).toSet().length != quiz.length) {
      throw const FormatException('Riwayat nilai kuis tidak valid.');
    }
    final history = data['history'] as List? ?? [];
    if (history.any((e) =>
        e is! Map ||
        e['ref'] is! String ||
        !_validRef(e['ref'] as String) ||
        e['status'] is! String ||
        !{'done', 'learning', 'none'}.contains(e['status']) ||
        e['time'] is! String)) {
      throw const FormatException('Riwayat hafalan tidak valid.');
    }
  }

  static bool _validRef(String ref) {
    final m = RegExp(r'^(\d{1,3}):(\d{1,3})$').firstMatch(ref);
    if (m == null) return false;
    final surah = int.parse(m.group(1)!);
    final ayah = int.parse(m.group(2)!);
    return surah >= 1 && surah <= 114 && ayah >= 1 && ayah <= 286;
  }
}

class BackupPreview {
  const BackupPreview({
    required this.createdAt,
    required this.data,
    required this.memorized,
    required this.learning,
    required this.bookmarks,
  });

  final DateTime createdAt;
  final Map<String, dynamic> data;
  final int memorized, learning, bookmarks;
}
