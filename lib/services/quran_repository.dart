import 'dart:convert';

import 'package:flutter/services.dart';

import 'tajweed_repository.dart';

class Verse {
  Verse(this.surah, this.number, this.arabic, this.translation, this.audio);
  final int surah, number;
  final String arabic, translation;
  final Map<String, String> audio;
  String get ref => '$surah:$number';
}

class Chapter {
  Chapter(this.number, this.name, this.arabic, this.count);
  final int number, count;
  final String name, arabic;
}

class QuranRepository {
  final List<Chapter> chapters = [];
  final List<List<int>> juz = [];
  final Map<int, List<Verse>> _cache = {};
  TajweedRepository? _uthmaniEdition;

  Future<void> initialize() async {
    final rows = jsonDecode(
      await rootBundle.loadString('assets/data/surahs.json'),
    ) as List;
    chapters
      ..clear()
      ..addAll(
        rows.map(
          (dynamic s) => Chapter(
            s['nomor'] as int,
            s['namaLatin'] as String,
            s['nama'] as String,
            s['jumlahAyat'] as int,
          ),
        ),
      );
    final bounds =
        jsonDecode(await rootBundle.loadString('assets/data/juz.json')) as List;
    juz
      ..clear()
      ..addAll(
        bounds.map((dynamic b) => <int>[b['surah'] as int, b['ayah'] as int]),
      );
    if (chapters.length != 114 || juz.length != 30) {
      throw const FormatException('Incomplete Quran');
    }
    // Preload and validate the full Uthmani Hafs edition before showing the
    // app. Widgets must not start the first large asset load inside a Flutter
    // fake-async frame (which can leave a FutureBuilder waiting indefinitely).
    // This also makes it impossible to show Arabic from a mixed edition.
    _uthmaniEdition = await TajweedRepository.shared();
  }

  Future<List<Verse>> surah(int number) async {
    if (_cache.containsKey(number)) return _cache[number]!;
    final d = jsonDecode(
      await rootBundle.loadString('assets/data/$number.json'),
    ) as Map;
    // Use the same verified Uthmani Hafs edition throughout the app.
    // Keep EQuran.id translations, per-ayah audio, and stable surah:ayah IDs.
    // Never mix a different Arabic edition into the verified tajwid offsets.
    final edition = _uthmaniEdition;
    if (edition == null) {
      throw StateError('QuranRepository.initialize() must be completed first');
    }
    final verses = <Verse>[];
    for (final dynamic entry in d['ayat'] as List) {
      final ayah = entry['nomorAyat'] as int;
      if (ayah != verses.length + 1) {
        throw FormatException('Invalid Quran verse sequence: $number:$ayah');
      }
      final uthmani = edition.verse(number, ayah);
      if (uthmani == null || uthmani.text.isEmpty) {
        throw FormatException('Missing Uthmani Hafs verse: $number:$ayah');
      }
      verses.add(
        Verse(
          number,
          ayah,
          uthmani.text,
          entry['teksIndonesia'] as String,
          Map<String, String>.from(entry['audio'] as Map),
        ),
      );
    }
    if (verses.length != chapters[number - 1].count) {
      throw const FormatException('Incomplete verses');
    }
    return _cache[number] = verses;
  }

  /// Returns the juz containing a valid surah/ayah reference, if any.
  /// Juz boundaries come from the verified offline metadata.
  int? juzForVerse(int surahNumber, int verseNumber) {
    if (surahNumber < 1 ||
        surahNumber > chapters.length ||
        verseNumber < 1 ||
        verseNumber > chapters[surahNumber - 1].count ||
        juz.length != 30) {
      return null;
    }
    var result = 1;
    for (var i = 0; i < juz.length; i++) {
      final boundary = juz[i];
      if (surahNumber > boundary[0] ||
          (surahNumber == boundary[0] && verseNumber >= boundary[1])) {
        result = i + 1;
      } else {
        break;
      }
    }
    return result;
  }

  Future<List<Verse>> juzVerses(int number) async {
    final start = juz[number - 1], end = number == 30 ? [115, 1] : juz[number];
    final result = <Verse>[];
    for (var s = start[0]; s <= end[0] && s <= 114; s++) {
      result.addAll(
        (await surah(s)).where(
          (v) =>
              (s != start[0] || v.number >= start[1]) &&
              (s != end[0] || v.number < end[1]),
        ),
      );
    }
    return result;
  }
}
