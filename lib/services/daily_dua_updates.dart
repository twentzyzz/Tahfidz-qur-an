import 'dart:convert';

import 'package:http/http.dart' as http;

import 'app_store.dart';
import 'daily_dua_catalog.dart';

/// Public reviewed supplements. Bundled Quran, hadith and the original 12
/// prayers cannot be modified by downloaded content.
class DailyDuaUpdates {
  DailyDuaUpdates(this.store, {http.Client? client, Uri? endpoint})
      : _client = client ?? http.Client(),
        _ownsClient = client == null,
        endpoint = endpoint ?? Uri.parse(
          'https://raw.githubusercontent.com/twentzyzz/Tahfidz-qur-an/'
          'main/content/daily_duas.json',
        );

  static const cacheKey = 'reviewedDailyDuaSupplementV1';
  static const maxResponseBytes = 128 * 1024;
  static const maxEntries = 100;

  final AppStore store;
  final http.Client _client;
  final bool _ownsClient;
  final Uri endpoint;

  bool _loading = false;
  bool get loading => _loading;

  void dispose() {
    if (_ownsClient) _client.close();
  }

  /// Invalid or old cache never hides the shipped prayers.
  List<DailyDua> get available {
    try {
      final cached = store.get<String>(cacheKey, '');
      if (cached.isEmpty) return DailyDuaCatalog.items;
      return [
        ...DailyDuaCatalog.items,
        ...parseSupplement(cached),
      ];
    } catch (_) {
      return DailyDuaCatalog.items;
    }
  }

  /// Returns true only after a valid newer supplemental document was saved.
  /// Network or editorial errors leave the last valid cache untouched.
  Future<bool> refresh() async {
    if (_loading) return false;
    _loading = true;
    try {
      if (endpoint.scheme != 'https') return false;
      // Only the established GitHub content repository is trusted.
      if (endpoint.host != 'raw.githubusercontent.com' ||
          endpoint.path !=
              '/twentzyzz/Tahfidz-qur-an/main/content/daily_duas.json') {
        return false;
      }
      final response = await _client.get(
        endpoint,
        headers: const {'Accept': 'application/json'},
      ).timeout(const Duration(seconds: 8));
      if (response.statusCode != 200 ||
          response.bodyBytes.length > maxResponseBytes) {
        return false;
      }
      final text = utf8.decode(response.bodyBytes);
      parseSupplement(text); // Validate everything before touching disk.
      if (text == store.get<String>(cacheKey, '')) return false;
      await store.set(cacheKey, text);
      return true;
    } catch (_) {
      return false;
    } finally {
      _loading = false;
    }
  }

  /// Extra prayers only: existing bundled text is immutable. Every item needs
  /// a source and explicit review marker; no generative content is accepted.
  static List<DailyDua> parseSupplement(String raw) {
    if (utf8.encode(raw).length > maxResponseBytes) {
      throw const FormatException('Daily dua supplement is too large');
    }
    final json = jsonDecode(raw);
    if (json is! Map<String, dynamic> ||
        json['schema'] != 1 ||
        json['reviewed'] != true ||
        json['items'] is! List) {
      throw const FormatException('Unsupported or unreviewed content');
    }
    final entries = json['items'] as List;
    if (entries.length > maxEntries) {
      throw const FormatException('Too many prayers');
    }
    final seen = DailyDuaCatalog.items.map((dua) => dua.id).toSet();
    final result = <DailyDua>[];
    for (final entry in entries) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Invalid prayer object');
      }
      String field(String name) {
        final value = entry[name];
        if (value is! String ||
            value.trim().isEmpty ||
            value.length > 2500 ||
            value.contains(RegExp(r'[\u0000-\u0008\u000B\u000C\u000E-\u001F]'))) {
          throw FormatException('Invalid $name');
        }
        return value.trim();
      }
      final id = field('id');
      if (!RegExp(r'^[a-z0-9][a-z0-9-]{2,63}$').hasMatch(id) ||
          !seen.add(id)) {
        throw const FormatException('Duplicate or invalid prayer ID');
      }
      final category = field('category');
      if (!DailyDuaCatalog.categories.contains(category) ||
          category == 'Semua') {
        throw const FormatException('Unknown category');
      }
      final sourceUrl = field('sourceUrl');
      final sourceUri = Uri.tryParse(sourceUrl);
      if (sourceUri == null ||
          sourceUri.scheme != 'https' ||
          !{'quran.com', 'sunnah.com'}.contains(sourceUri.host) ||
          sourceUri.userInfo.isNotEmpty) {
        throw const FormatException('Untrusted prayer reference');
      }
      final arabic = field('arabic');
      if (!RegExp(r'[\u0621-\u064A]').hasMatch(arabic)) {
        throw const FormatException('Arabic text is missing');
      }
      result.add(DailyDua(
        id: id,
        title: field('title'),
        titleEn: field('titleEn'),
        category: category,
        arabic: arabic,
        latin: field('latin'),
        meaning: field('meaning'),
        meaningEn: field('meaningEn'),
        source: field('source'),
        sourceUrl: sourceUrl,
      ));
    }
    return result;
  }
}
