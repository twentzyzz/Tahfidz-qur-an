import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tahfidz_quran/services/tajweed_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Source edition hash matches Quran.ws pinned annotations', () async {
    final raw = jsonDecode(await rootBundle.loadString(TajweedRepository.assetPath))
        as Map<String, dynamic>;
    final verses = Map<String, dynamic>.from(raw['verses'] as Map);
    final refs = verses.keys.toList()
      ..sort((a, b) {
        final aa = a.split(':').map(int.parse).toList();
        final bb = b.split(':').map(int.parse).toList();
        return aa.first.compareTo(bb.first) != 0
            ? aa.first.compareTo(bb.first)
            : aa.last.compareTo(bb.last);
      });
    final canonical = refs.map((ref) {
      final text = (verses[ref] as List).first as String;
      return ref + String.fromCharCode(0) + text;
    }).join(String.fromCharCode(1));
    final digest = sha256.convert(utf8.encode(canonical)).toString();

    expect(raw['editionSha256'], TajweedRepository.sourceEditionDigest);
    expect(digest, TajweedRepository.sourceEditionDigest);
    expect(refs.length, 6236);
    expect(refs.first, '1:1');
    expect(refs.last, '114:6');
  });

  test('Every verse has valid ordered annotations and exact text restoration', () async {
    final source = await TajweedRepository.load();
    expect(source.verseCount, 6236);
    expect(source.verse(1, 1)!.marks, isNotEmpty);
    expect(source.verse(20, 1)!.marks, isEmpty);
    for (var surah = 1; surah <= 114; surah++) {
      for (var ayah = 1;; ayah++) {
        final verse = source.verse(surah, ayah);
        if (verse == null) break;
        final colored = tajweedSegments(verse);
        expect(colored.map((s) => s.text).join(), verse.text);
        final plain = tajweedSegments(verse, colorsEnabled: false);
        expect(plain, hasLength(1));
        expect(plain.single.text, verse.text);
        var cursor = 0;
        for (final mark in verse.marks) {
          expect(mark.start, greaterThanOrEqualTo(cursor));
          expect(mark.end, lessThanOrEqualTo(verse.text.length));
          expect(mark.end, greaterThan(mark.start));
          cursor = mark.end;
        }
      }
    }
  });
}
