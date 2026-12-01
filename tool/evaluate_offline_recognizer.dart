// Local-only evaluation on a user-supplied, licensed JSONL dataset.
import 'dart:convert';
import 'dart:io';

import 'package:tahfidz_quran/services/offline_recitation/arabic_text.dart';
import 'package:tahfidz_quran/services/offline_recitation/recognition.dart';
import 'package:tahfidz_quran/services/offline_recitation/text_metrics.dart';
import 'package:tahfidz_quran/services/offline_recitation/worker.dart';

void main(List<String> args) {
  if (args.length != 2) {
    throw ArgumentError(
      'Usage: dart run tool/evaluate_offline_recognizer.dart MODEL_DIRECTORY DATASET.jsonl',
    );
  }
  final dataset = File(args[1]).absolute;
  var wordEdits = 0,
      words = 0,
      characterEdits = 0,
      characters = 0,
      total = 0,
      failed = 0;
  final reasons = <String, int>{};
  final latencies = <int>[];
  for (final line in dataset.readAsLinesSync().where(
    (line) => line.trim().isNotEmpty,
  )) {
    final row = jsonDecode(line) as Map<String, dynamic>;
    if ((row['license'] as String? ?? '').trim().isEmpty) {
      throw ArgumentError(
        'Every sample must record its source/permission in license.',
      );
    }
    final referenceText = row['reference'] as String;
    final reference = arabicWords(referenceText);
    if (reference.isEmpty) {
      throw ArgumentError('Reference must contain Arabic words.');
    }
    final path = File.fromUri(
      dataset.parent.uri.resolve(row['audio'] as String),
    ).path;
    final watch = Stopwatch()..start();
    RecognitionResult result;
    try {
      result = recognizeWhisper(args[0], path);
    } on Exception {
      result = const RecognitionResult(
        text: '',
        model: offlineModelId,
        reason: 'inferenceFailed',
      );
    } on StateError {
      result = const RecognitionResult(
        text: '',
        model: offlineModelId,
        reason: 'inferenceFailed',
      );
    }
    watch.stop();
    latencies.add(watch.elapsedMilliseconds);
    final heard = arabicWords(result.text);
    final expectedCharacters = normalizeArabic(row['reference'] as String)
        .replaceAll(' ', '')
        .runes
        .toList();
    final heardCharacters = normalizeArabic(result.text)
        .replaceAll(' ', '')
        .runes
        .toList();
    final we = editDistance(reference, heard),
        ce = editDistance(expectedCharacters, heardCharacters);
    wordEdits += we;
    words += reference.length;
    characterEdits += ce;
    characters += expectedCharacters.length;
    total++;
    final reason = result.reason;
    if (reason != null) {
      failed++;
      reasons.update(reason, (count) => count + 1, ifAbsent: () => 1);
    }
    stdout.writeln(
      jsonEncode({
        'id': row['id'],
        'wer': we / reference.length,
        'cer': ce / expectedCharacters.length,
        'latencyMs': watch.elapsedMilliseconds,
        'reason': result.reason,
        'status': 'unassessed',
      }),
    );
  }
  latencies.sort();
  int? percentile(double fraction) => latencies.isEmpty
      ? null
      : latencies[(latencies.length * fraction).ceil() - 1];
  stdout.writeln(
    jsonEncode({
      'samples': total,
      'model': offlineModelId,
      'wer': words == 0 ? null : wordEdits / words,
      'cer': characters == 0 ? null : characterEdits / characters,
      'failedAudio': failed,
      'failuresByReason': reasons,
      'latencyP50Ms': percentile(0.50),
      'latencyP95Ms': percentile(0.95),
      'abstentions': total,
      'falsePositiveRate': null,
      'note': 'No calibrated verdicts: false-positive rate is undefined, not zero. No raw audio/transcripts stored.',
    }),
  );
}
