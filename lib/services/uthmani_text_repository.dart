import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/services.dart';

/// Small, read-only Quran.ws Uthmani Hafs Arabic edition for every reader.
///
/// This asset is derived *without changing any Arabic text* from the larger
/// verified tajwid edition. Keeping the marks separate avoids decoding ~2 MB
/// of tajwid spans just to show the home screen or read a surah.
class UthmaniTextRepository {
  UthmaniTextRepository._(this._verses);

  static const assetPath = 'assets/uthmani/uthmani_hafs_text_0_4_2.json';
  static const sourceEditionDigest =
      'b5d29736bb3ef49d9d331c4e60a59d83fe899b921e9e8dc35911bd4a18ce55f3';

  final Map<String, String> _verses;
  static Future<UthmaniTextRepository>? _shared;

  static Future<UthmaniTextRepository> shared() =>
      _shared ??= load().catchError((Object error) {
        _shared = null;
        throw error;
      });

  static Future<UthmaniTextRepository> load() async {
    final raw = jsonDecode(await rootBundle.loadString(assetPath));
    if (raw is! Map ||
        raw['id'] != 'uthmani-hafs' ||
        raw['riwayah'] != 'hafs-an-asim' ||
        raw['corpusVersion'] != '0.4.2' ||
        raw['editionSha256'] != sourceEditionDigest) {
      throw const FormatException('Incompatible Uthmani Hafs edition');
    }

    final source = raw['verses'];
    if (source is! Map || source.length != 6236) {
      throw const FormatException('Incomplete Uthmani Hafs edition');
    }

    final validated = <String, String>{};
    for (final entry in source.entries) {
      if (entry.key is! String ||
          !RegExp(r'^\d+:\d+$').hasMatch(entry.key) ||
          entry.value is! String ||
          (entry.value as String).isEmpty) {
        throw const FormatException('Malformed Uthmani Hafs ayah');
      }
      validated[entry.key as String] = entry.value as String;
    }

    final refs = validated.keys.toList()
      ..sort((a, b) {
        final left = a.split(':').map(int.parse).toList();
        final right = b.split(':').map(int.parse).toList();
        final surah = left.first.compareTo(right.first);
        return surah != 0 ? surah : left.last.compareTo(right.last);
      });
    final canonical = refs
        .map((ref) => '$ref\u0000${validated[ref]!}')
        .join('\u0001');
    if (sha256.convert(utf8.encode(canonical)).toString() !=
        sourceEditionDigest) {
      throw const FormatException('Uthmani Hafs text checksum mismatch');
    }
    return UthmaniTextRepository._(Map.unmodifiable(validated));
  }

  String? verse(int surah, int ayah) => _verses['$surah:$ayah'];
  int get verseCount => _verses.length;
}
