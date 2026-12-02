import 'dart:convert';

import 'package:flutter/services.dart';

/// A display-only set of precomputed Quran.ws tajwid spans for Hafs.
enum TajweedKind {
  iqlab,
  ikhfa,
  idgham,
  ghunnah,
  qalqalah,
  madd,
  izhar,
}

class TajweedMark {
  const TajweedMark(this.start, this.end, this.kind);
  final int start, end;
  final TajweedKind kind;
}

class TajweedVerse {
  const TajweedVerse(this.text, this.marks);
  final String text;
  final List<TajweedMark> marks;
}

class TajweedSegment {
  const TajweedSegment(this.text, this.kind);
  final String text;
  final TajweedKind? kind;
}

/// Makes coloured spans without adding, removing or normalising Arabic text.
/// All offsets are UTF-16 as well as Unicode code points for this source
/// edition (the entire source edition uses BMP Arabic characters).
List<TajweedSegment> tajweedSegments(
  TajweedVerse verse, {
  bool colorsEnabled = true,
}) {
  if (!colorsEnabled || verse.marks.isEmpty) {
    return [TajweedSegment(verse.text, null)];
  }
  final parts = <TajweedSegment>[];
  var cursor = 0;
  for (final mark in verse.marks) {
    if (mark.start > cursor) {
      parts.add(TajweedSegment(verse.text.substring(cursor, mark.start), null));
    }
    parts.add(
      TajweedSegment(
        verse.text.substring(mark.start, mark.end),
        mark.kind,
      ),
    );
    cursor = mark.end;
  }
  if (cursor < verse.text.length) {
    parts.add(TajweedSegment(verse.text.substring(cursor), null));
  }
  return parts;
}

/// The bundled text and offsets are a matched *edition*. Never apply these
/// offsets to the EQuran.id text used by the normal MushafReader.
class TajweedRepository {
  TajweedRepository._(this._verses);

  static const assetPath = 'assets/tajweed/uthmani_hafs_0_4_2.json';
  static const sourceEditionDigest =
      'b5d29736bb3ef49d9d331c4e60a59d83fe899b921e9e8dc35911bd4a18ce55f3';

  final Map<String, TajweedVerse> _verses;

  static Future<TajweedRepository>? _shared;

  static Future<TajweedRepository> shared() =>
      _shared ??= load().catchError((Object error) {
        _shared = null;
        throw error;
      });

  static Future<TajweedRepository> load() async {
    final data = jsonDecode(await rootBundle.loadString(assetPath));
    if (data is! Map) throw const FormatException('Invalid tajwid dataset');
    if (data['id'] != 'uthmani-hafs' ||
        data['riwayah'] != 'hafs-an-asim' ||
        data['corpusVersion'] != '0.4.2' ||
        data['editionSha256'] != sourceEditionDigest) {
      throw const FormatException('Incompatible tajwid edition');
    }
    final categoryNames = (data['categories'] as List?)
        ?.whereType<String>()
        .toList();
    if (categoryNames == null ||
        categoryNames.join(',') != TajweedKind.values.map((e) => e.name).join(',')) {
      throw const FormatException('Unknown tajwid categories');
    }

    final rawVerses = data['verses'];
    if (rawVerses is! Map || rawVerses.length != 6236) {
      throw const FormatException('Incomplete tajwid edition');
    }
    final validated = <String, TajweedVerse>{};
    for (final entry in rawVerses.entries) {
      final ref = entry.key;
      final row = entry.value;
      if (ref is! String ||
          !RegExp(r'^\d+:\d+$').hasMatch(ref) ||
          row is! List ||
          row.length != 2 ||
          row.first is! String ||
          row.last is! List) {
        throw const FormatException('Malformed tajwid verse');
      }
      final text = row.first as String;
      // The source uses only BMP characters; Dart String offsets must match.
      if (text.isEmpty || text.runes.length != text.length) {
        throw const FormatException('Tajwid script offset mismatch');
      }
      final marks = <TajweedMark>[];
      var previousEnd = 0;
      for (final encoded in row.last as List) {
        if (encoded is! List ||
            encoded.length != 3 ||
            encoded[0] is! int ||
            encoded[1] is! int ||
            encoded[2] is! int) {
          throw const FormatException('Malformed tajwid offset');
        }
        final start = encoded[0] as int;
        final end = encoded[1] as int;
        final kind = encoded[2] as int;
        if (start < previousEnd ||
            start < 0 ||
            end <= start ||
            end > text.length ||
            kind < 0 ||
            kind >= TajweedKind.values.length) {
          throw const FormatException('Tajwid mark outside source edition');
        }
        marks.add(TajweedMark(start, end, TajweedKind.values[kind]));
        previousEnd = end;
      }
      validated[ref] = TajweedVerse(text, List.unmodifiable(marks));
    }
    return TajweedRepository._(Map.unmodifiable(validated));
  }

  TajweedVerse? verse(int surah, int ayah) => _verses['$surah:$ayah'];
  int get verseCount => _verses.length;
}
