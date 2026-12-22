import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'daily_dua_catalog.dart';

/// M9: optional additions to Doa Harian, read from a reviewed JSON file on
/// the repository's main branch. The 12 bundled duas are never overwritten.
///
/// A response that is missing, invalid, older or unavailable leaves the last
/// verified local copy intact. Quran verses and AI models are NOT remotely
/// updated by this service.
class DailyDuaUpdatesService {
  DailyDuaUpdatesService({
    required this.prefs,
    http.Client? client,
    Uri? endpoint,
  })  : _client = client,
        endpoint = endpoint ?? defaultEndpoint;

  final SharedPreferences prefs;
  final http.Client? _client;
  final Uri endpoint;

  static final Uri defaultEndpoint = Uri.https(
    'raw.githubusercontent.com',
    '/twentzyzz/Tahfidz-qur-an/main/content/daily_dua_updates_v1.json',
  );
  static const cacheKey = 'daily_dua_remote_v1';
  static const _maxBytes = 64 * 1024;
  static const _maxItems = 50;

  DailyDuaUpdateSnapshot get cached {
    final raw = prefs.getString(cacheKey);
    if (raw == null) return const DailyDuaUpdateSnapshot();
    try {
      return _parse(raw);
    } on FormatException {
      return const DailyDuaUpdateSnapshot();
    } on TypeError {
      return const DailyDuaUpdateSnapshot();
    }
  }

  /// Attempts a network check, then returns remote additions and whether a
  /// *valid* response was received. Failure is not fatal and never clears data.
  Future<DailyDuaUpdateSnapshot> refresh() async {
    final previous = cached;
    final client = _client ?? http.Client();
    try {
      final response = await client
          .get(endpoint, headers: {'Accept': 'application/json'})
          .timeout(const Duration(seconds: 8));
      if (response.statusCode != 200 ||
          response.bodyBytes.length > _maxBytes) {
        return previous;
      }
      // Reject malformed UTF-8, not just malformed JSON.
      final raw = utf8.decode(response.bodyBytes, allowMalformed: false);
      final next = _parse(raw);
      if (next.revision < previous.revision) return previous;
      // Revisions are monotonic; an update is committed only if a valid
      // manifest was received and storage accepted it.
      if (next.revision > previous.revision ||
          prefs.getString(cacheKey) == null) {
        if (!await prefs.setString(cacheKey, raw)) return previous;
      } else if (next.revision == previous.revision &&
          prefs.getString(cacheKey) != raw) {
        // A published revision cannot silently change in place. Author must
        // bump revision and have the new content reviewed.
        return previous;
      }
      return DailyDuaUpdateSnapshot(
        revision: next.revision,
        items: next.items,
        checkedOnline: true,
      );
    } catch (_) {
      return previous;
    } finally {
      if (_client == null) client.close();
    }
  }

  DailyDuaUpdateSnapshot _parse(String raw) {
    if (utf8.encode(raw).length > _maxBytes) {
      throw const FormatException('Remote dua payload is too large');
    }
    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic> ||
        decoded['schemaVersion'] != 1 ||
        decoded['revision'] is! int ||
        (decoded['revision'] as int) < 1 ||
        decoded['revision'] > 999999999 ||
        decoded['items'] is! List) {
      throw const FormatException('Invalid remote dua manifest');
    }
    final values = decoded['items'] as List;
    if (values.length > _maxItems) {
      throw const FormatException('Too many remote duas');
    }
    final builtinIds = DailyDuaCatalog.items.map((dua) => dua.id).toSet();
    final ids = <String>{};
    final items = <DailyDua>[];
    for (final value in values) {
      if (value is! Map<String, dynamic>) {
        throw const FormatException('Invalid dua entry');
      }
      String field(String key, int max) {
        final v = value[key];
        if (v is! String || v.trim().isEmpty || v.length > max) {
          throw FormatException('Invalid dua field: $key');
        }
        return v.trim();
      }

      final id = field('id', 64);
      final title = field('title', 150);
      final titleEn = field('titleEn', 150);
      final category = field('category', 40);
      final arabic = field('arabic', 1800);
      final latin = field('latin', 1800);
      final meaning = field('meaning', 1800);
      final meaningEn = field('meaningEn', 1800);
      final source = field('source', 180);
      final sourceUrl = field('sourceUrl', 400);
      final uri = Uri.tryParse(sourceUrl);

      if (!RegExp(r'^[a-z][a-z0-9-]{2,63}$').hasMatch(id) ||
          builtinIds.contains(id) ||
          !ids.add(id) ||
          !DailyDuaCatalog.categories.contains(category) ||
          category == 'Semua' ||
          !RegExp(r'[\u0600-\u06ff]').hasMatch(arabic) ||
          uri == null ||
          uri.scheme != 'https' ||
          !{'quran.com', 'sunnah.com'}.contains(uri.host) ||
          uri.pathSegments.isEmpty ||
          uri.userInfo.isNotEmpty ||
          uri.hasPort) {
        throw FormatException('Untrusted remote dua: $id');
      }
      items.add(DailyDua(
        id: id,
        title: title,
        titleEn: titleEn,
        category: category,
        arabic: arabic,
        latin: latin,
        meaning: meaning,
        meaningEn: meaningEn,
        source: source,
        sourceUrl: sourceUrl,
      ));
    }
    return DailyDuaUpdateSnapshot(
      revision: decoded['revision'] as int,
      items: List.unmodifiable(items),
    );
  }
}

class DailyDuaUpdateSnapshot {
  const DailyDuaUpdateSnapshot({
    this.revision = 0,
    this.items = const [],
    this.checkedOnline = false,
  });

  final int revision;
  final List<DailyDua> items;
  final bool checkedOnline;
}
