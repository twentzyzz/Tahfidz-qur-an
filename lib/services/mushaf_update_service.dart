import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

/// Reports the installed Android package version, never a hard-coded value.
class InstalledMushafVersion {
  const InstalledMushafVersion(this.name, this.code, {int? baseCode})
    : baseCode = baseCode ?? code;

  // Flutter adds an ABI-specific offset to code for split APKs.
  final int baseCode;
  final String name;
  final int code;
}

enum UpdateCheckStatus {
  available,
  upToDate,
  noRelease,
  unavailable,
  unsupported,
}

class UpdateCheckResult {
  const UpdateCheckResult(this.status, {this.current, this.latest});
  final UpdateCheckStatus status;
  final InstalledMushafVersion? current;
  final String? latest;
}

class MushafUpdateService {
  MushafUpdateService({
    http.Client? client,
    Future<InstalledMushafVersion?> Function()? installedVersion,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _installedVersion = installedVersion ?? androidInstalledVersion;

  static const _channel = MethodChannel('id.tahfidz.tahfidz_quran/updates');
  static final Uri releaseApi = Uri.https(
    'api.github.com',
    '/repos/twentzyzz/Tahfidz-qur-an/releases/latest',
  );
  static const officialReleasesPage =
      'https://github.com/twentzyzz/Tahfidz-qur-an/releases/latest';

  final http.Client _client;
  final bool _ownsClient;
  final Future<InstalledMushafVersion?> Function() _installedVersion;

  void dispose() {
    if (_ownsClient) _client.close();
  }

  static Future<InstalledMushafVersion?> androidInstalledVersion() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return null;
    try {
      final value = await _channel.invokeMapMethod<String, dynamic>(
        'getVersion',
      );
      if (value == null || value['name'] is! String || value['code'] is! int) {
        return null;
      }
      final name = value['name'] as String;
      final code = value['code'] as int;
      final baseCode = value['baseCode'];
      if (parseVersion(name) == null ||
          baseCode is! int ||
          baseCode < 1 ||
          code < baseCode) {
        return null;
      }
      return InstalledMushafVersion(name, code, baseCode: baseCode);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  /// A safe, user-initiated navigation to the official GitHub releases page.
  /// No downloads, installs, or execution occur automatically.
  static Future<bool> openOfficialReleasePage() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return false;
    try {
      return await _channel.invokeMethod<bool>('openOfficialReleases') ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  /// Supports v1.2.3 or v1.2.3+4 only; pre-releases are excluded.
  static List<int>? parseVersion(String text) {
    final match = RegExp(r'^v?(\d+)\.(\d+)\.(\d+)(?:\+(\d+))?$')
        .firstMatch(text.trim());
    if (match == null) return null;
    final numbers = <int>[];
    for (var i = 1; i <= 4; i++) {
      final part = match.group(i);
      if (part == null) {
        numbers.add(0);
      } else {
        final value = int.tryParse(part);
        if (value == null || value > 2147483647) return null;
        numbers.add(value);
      }
    }
    return numbers;
  }

  static bool isNewer(String installed, String offered) {
    final current = parseVersion(installed);
    final latest = parseVersion(offered);
    if (current == null || latest == null) return false;
    // An official build must advance the Android build number as well.
    final hasBuildOnBoth = installed.contains('+') && offered.contains('+');
    if (hasBuildOnBoth && latest[3] <= current[3]) return false;
    for (var i = 0; i < 3; i++) {
      if (latest[i] != current[i]) return latest[i] > current[i];
    }
    return hasBuildOnBoth;
  }

  Future<UpdateCheckResult> check() async {
    final current = await _installedVersion();
    if (current == null) {
      return const UpdateCheckResult(UpdateCheckStatus.unsupported);
    }

    try {
      final response = await _client
          .get(
            releaseApi,
            headers: const {'Accept': 'application/vnd.github+json'},
          )
          .timeout(const Duration(seconds: 8));

      if (response.statusCode == 404) {
        return UpdateCheckResult(UpdateCheckStatus.noRelease, current: current);
      }
      if (response.statusCode != 200 ||
          response.bodyBytes.length > 128 * 1024) {
        return UpdateCheckResult(
          UpdateCheckStatus.unavailable,
          current: current,
        );
      }

      final payload = jsonDecode(utf8.decode(response.bodyBytes));
      if (payload is! Map<String, dynamic> ||
          payload['draft'] != false ||
          payload['prerelease'] != false ||
          payload['tag_name'] is! String) {
        return UpdateCheckResult(
          UpdateCheckStatus.unavailable,
          current: current,
        );
      }
      final tag = payload['tag_name'] as String;
      if (parseVersion(tag) == null) {
        return UpdateCheckResult(
          UpdateCheckStatus.unavailable,
          current: current,
        );
      }

      // Never report an installable update without an actual APK asset.
      // An official source-code-only GitHub release is not an Android update.
      final assets = payload['assets'];
      final hasApk =
          assets is List &&
          assets.any((asset) {
            if (asset is! Map<String, dynamic>) return false;
            final name = asset['name'];
            return name is String &&
                RegExp(r'^Mushaf-[a-zA-Z0-9_.-]+\.apk$').hasMatch(name) &&
                asset['state'] == 'uploaded';
          });
      if (!hasApk) {
        return UpdateCheckResult(UpdateCheckStatus.noRelease, current: current);
      }

      return UpdateCheckResult(
        isNewer('${current.name.split('+').first}+${current.baseCode}', tag)
            ? UpdateCheckStatus.available
            : UpdateCheckStatus.upToDate,
        current: current,
        latest: tag,
      );
    } catch (_) {
      return UpdateCheckResult(UpdateCheckStatus.unavailable, current: current);
    }
  }
}
