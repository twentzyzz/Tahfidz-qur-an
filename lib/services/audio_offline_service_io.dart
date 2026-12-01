// ignore_for_file: prefer_interpolation_to_compose_strings

import 'dart:async';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import 'audio_offline_models.dart';
import 'quran_repository.dart';

class _Cancelled implements Exception {
  const _Cancelled();
}

class _RetryableDownload extends HttpException {
  const _RetryableDownload(super.message, {super.uri});
}

/// Personal on-device cache. A file appears only after its full download.
class AudioOfflineService extends ChangeNotifier {
  AudioOfflineService({
    http.Client? client,
    Future<Directory> Function()? directoryProvider,
  }) : _client = client ?? http.Client(),
       _ownsClient = client == null,
       _directoryProvider = directoryProvider ?? getApplicationSupportDirectory;

  static const maxVerseBytes = 25 * 1024 * 1024;
  final http.Client _client;
  final bool _ownsClient;
  final Future<Directory> Function() _directoryProvider;

  bool _busy = false;
  bool _deleting = false;
  bool _disposed = false;
  Completer<void>? _cancellation;
  Completer<void>? _requestAbort;
  bool _cancel = false;
  String? _voice;
  int? _surah;
  int _completed = 0;
  int _total = 0;
  String? _error;

  bool get supported => true;
  bool get isDownloading => _busy;
  bool get cancelRequested => _cancel;
  String? get activeVoice => _voice;
  int? get activeSurah => _surah;
  int get completed => _completed;
  int get total => _total;
  String? get error => _error;

  void _validateVoice(String voice) {
    if (!RegExp(r'^0[1-6]$').hasMatch(voice)) {
      throw ArgumentError.value(voice, 'voice', 'Unknown reciter');
    }
  }

  Future<Directory> _folder(String voice, {bool create = false}) async {
    _validateVoice(voice);
    final root = await _directoryProvider();
    final dir = Directory(
      root.path +
          Platform.pathSeparator +
          'murottal_offline' +
          Platform.pathSeparator +
          voice,
    );
    if (create && !await dir.exists()) await dir.create(recursive: true);
    return dir;
  }

  File _file(Directory folder, Verse verse) => File(
    folder.path +
        Platform.pathSeparator +
        verse.surah.toString() +
        '_' +
        verse.number.toString() +
        '.mp3',
  );

  File _checksum(File file) => File('${file.path}.sha256');

  Future<bool> _hasMp3Frame(File file, int size) async {
    if (size < 4 || size > maxVerseBytes) return false;
    final input = await file.open();
    try {
      final header = await input.read(10);
      var frame = header;
      var offset = 0;
      if (header.length == 10 &&
          header[0] == 0x49 &&
          header[1] == 0x44 &&
          header[2] == 0x33) {
        var tagSize = 0;
        for (final byte in header.skip(6)) {
          if (byte >= 128) return false;
          tagSize = (tagSize << 7) | byte;
        }
        final hasFooter = header[3] == 4 && header[5] & 0x10 != 0;
        offset = 10 + tagSize + (hasFooter ? 10 : 0);
        if (offset + 4 > size) return false;
        await input.setPosition(offset);
        frame = await input.read(4);
      }
      if (frame.length < 4 || frame[0] != 0xff || frame[1] & 0xe6 != 0xe2) {
        return false;
      }
      final version = (frame[1] >> 3) & 3;
      final bitrateIndex = frame[2] >> 4;
      final rateIndex = (frame[2] >> 2) & 3;
      if (version == 1 ||
          bitrateIndex == 0 ||
          bitrateIndex == 15 ||
          rateIndex == 3) {
        return false;
      }
      const mpeg1Rates = [
        0,
        32,
        40,
        48,
        56,
        64,
        80,
        96,
        112,
        128,
        160,
        192,
        224,
        256,
        320,
      ];
      const otherRates = [
        0,
        8,
        16,
        24,
        32,
        40,
        48,
        56,
        64,
        80,
        96,
        112,
        128,
        144,
        160,
      ];
      final bitrate = (version == 3 ? mpeg1Rates : otherRates)[bitrateIndex];
      final sampleRate =
          const [44100, 48000, 32000][rateIndex] >>
          (version == 3
              ? 0
              : version == 2
              ? 1
              : 2);
      final frameSize =
          (version == 3 ? 144000 : 72000) * bitrate ~/ sampleRate +
          ((frame[2] >> 1) & 1);
      return size - offset >= frameSize;
    } finally {
      await input.close();
    }
  }

  Future<int> _verifiedSize(File file) async {
    if (!await file.exists()) return 0;
    final size = await file.length();
    if (!await _hasMp3Frame(file, size)) return 0;
    final checksum = _checksum(file);
    // Downloads from earlier app versions have no stored checksum.
    if (!await checksum.exists()) return size;
    if (await checksum.length() != 64) return 0;
    final expected = String.fromCharCodes(await checksum.readAsBytes());
    final actual = await sha256.bind(file.openRead()).first;
    return expected == actual.toString() ? size : 0;
  }

  Future<Uri?> cachedUri(Verse verse, String voice) async {
    try {
      final file = _file(await _folder(voice), verse);
      return await _verifiedSize(file) > 0 ? file.uri : null;
    } catch (_) {
      // Missing file or filesystem support must not break online playback.
      return null;
    }
  }

  Future<OfflineAudioSnapshot> snapshot(String voice) async {
    final dir = await _folder(voice);
    final counts = <int, int>{};
    var bytes = 0;
    if (!await dir.exists()) return OfflineAudioSnapshot(counts, bytes);
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is! File) continue;
      final match = RegExp(r'^(\d{1,3})_(\d{1,3})\.mp3$')
          .firstMatch(entity.uri.pathSegments.last);
      if (match == null) continue;
      final surah = int.parse(match.group(1)!);
      if (surah < 1 || surah > 114) continue;
      final int size;
      try {
        size = await _verifiedSize(entity);
      } on FileSystemException {
        // A file may have been removed while the directory was being listed.
        continue;
      } on FormatException {
        continue;
      }
      if (size <= 0) continue;
      counts[surah] = (counts[surah] ?? 0) + 1;
      bytes += size;
    }
    return OfflineAudioSnapshot(counts, bytes);
  }

  Future<void> downloadSurah(List<Verse> verses, String voice) async {
    if (_busy || _deleting) throw StateError('Audio storage is busy');
    if (verses.isEmpty) throw ArgumentError('No verses to download');
    _validateVoice(voice);
    final surah = verses.first.surah;
    if (surah < 1 ||
        surah > 114 ||
        verses.any((v) => v.surah != surah || !v.audio.containsKey(voice))) {
      throw ArgumentError('Invalid chapter or source');
    }
    _busy = true;
    _cancel = false;
    _cancellation = Completer<void>();
    _voice = voice;
    _surah = surah;
    _completed = 0;
    _total = verses.length;
    _error = null;
    notifyListeners();
    try {
      final dir = await _folder(voice, create: true);
      final unfinished = RegExp(r'^\d{1,3}_\d{1,3}\.mp3(?:\.sha256)?\.part$');
      await for (final entity in dir.list(followLinks: false)) {
        if (_cancel) break;
        if (entity is File &&
            unfinished.hasMatch(entity.uri.pathSegments.last)) {
          await _removeIfPresent(entity);
        }
      }
      for (final verse in verses) {
        if (_cancel) break;
        final destination = _file(dir, verse);
        if (await _verifiedSize(destination) == 0) {
          await _downloadWithRetry(verse, voice, destination);
        }
        _completed++;
        if (!_disposed) notifyListeners();
      }
    } on _Cancelled {
      // Already completed verses remain available.
    } on FileSystemException catch (e) {
      final code = e.osError?.errorCode;
      if (code == 28 || (Platform.isWindows && (code == 39 || code == 112))) {
        const error = OfflineAudioStorageFull();
        _error = error.toString();
        throw error;
      }
      _error = e.toString();
      rethrow;
    } catch (e) {
      _error = e.toString();
      rethrow;
    } finally {
      _busy = false;
      _cancellation = null;
      _voice = null;
      _surah = null;
      if (!_disposed) notifyListeners();
    }
  }

  Future<void> _downloadWithRetry(
    Verse verse,
    String voice,
    File target,
  ) async {
    for (var attempt = 0; ; attempt++) {
      if (_cancel) throw const _Cancelled();
      try {
        await _downloadOne(verse, voice, target);
        return;
      } catch (error) {
        if (_cancel) throw const _Cancelled();
        if (attempt == 2 ||
            (error is! _RetryableDownload &&
                error is! TimeoutException &&
                error is! SocketException &&
                error is! http.ClientException)) {
          rethrow;
        }
        await Future.any([
          Future<void>.delayed(Duration(milliseconds: 350 * (attempt + 1))),
          _cancellation!.future,
        ]);
      }
    }
  }

  Future<void> _downloadOne(Verse verse, String voice, File target) async {
    final uri = Uri.parse(verse.audio[voice]!);
    if (uri.scheme != 'https' || uri.host != 'cdn.equran.id') {
      throw const FormatException('Untrusted audio URL');
    }
    final temp = File('${target.path}.part');
    final checksum = _checksum(target);
    final temporaryChecksum = File('${checksum.path}.part');
    final abort = Completer<void>();
    _requestAbort = abort;
    const idleTimeout = Duration(seconds: 40);
    final deadline = Timer(const Duration(minutes: 2), () {
      if (!abort.isCompleted) abort.complete();
    });
    try {
      final response = await _client
          .send(
            http.AbortableRequest('GET', uri, abortTrigger: abort.future)
              ..followRedirects = false,
          )
          .timeout(idleTimeout);
      final status = response.statusCode;
      if (status == 408 || status == 429 || status >= 500) {
        throw _RetryableDownload('Audio HTTP $status', uri: uri);
      }
      if (status != 200) throw HttpException('Audio HTTP $status', uri: uri);
      final type = response.headers['content-type']?.toLowerCase() ?? '';
      if (type.isNotEmpty &&
          !type.startsWith('audio/') &&
          !type.startsWith('application/octet-stream') &&
          !type.startsWith('binary/octet-stream')) {
        throw const FormatException('Response is not audio');
      }
      final expectedSize = response.contentLength;
      if (expectedSize != null && expectedSize > maxVerseBytes) {
        throw const FormatException('Audio exceeds 25 MB');
      }
      if (_cancel) throw const _Cancelled();
      final output = await temp.open(mode: FileMode.write);
      var size = 0;
      try {
        await for (final chunk in response.stream.timeout(idleTimeout)) {
          if (_cancel) throw const _Cancelled();
          size += chunk.length;
          if (size > maxVerseBytes) {
            throw const FormatException('Audio exceeds 25 MB');
          }
          await output.writeFrom(chunk);
        }
        await output.flush();
      } finally {
        await output.close();
      }
      if (expectedSize != null && size != expectedSize) {
        throw _RetryableDownload('Incomplete audio response', uri: uri);
      }
      if (!await _hasMp3Frame(temp, size)) {
        throw const FormatException('Response is not a valid MP3');
      }
      final digest = await sha256.bind(temp.openRead()).first;
      await temporaryChecksum.writeAsString(digest.toString(), flush: true);
      if (_cancel) throw const _Cancelled();
      // Commit the checksum before exposing the final MP3.
      await temporaryChecksum.rename(checksum.path);
      await temp.rename(target.path);
    } finally {
      deadline.cancel();
      if (!abort.isCompleted) abort.complete();
      _requestAbort = null;
      await _removeIfPresent(temp);
      await _removeIfPresent(temporaryChecksum);
    }
  }

  Future<void> _removeIfPresent(File file) async {
    try {
      await file.delete();
    } on FileSystemException {
      if (await file.exists()) rethrow;
    }
  }

  void cancel() {
    if (!_busy || _cancel) return;
    _cancel = true;
    _cancellation?.complete();
    final abort = _requestAbort;
    if (abort != null && !abort.isCompleted) abort.complete();
    if (!_disposed) notifyListeners();
  }

  Future<void> deleteSurah(int surah, String voice) async {
    if (_busy || _deleting) throw StateError('Audio storage is busy');
    if (surah < 1 || surah > 114) throw ArgumentError.value(surah, 'surah');
    _deleting = true;
    try {
      final dir = await _folder(voice);
      if (!await dir.exists()) return;
      final pattern = RegExp(
        '^${surah}_[0-9]{1,3}\\.mp3(?:\\.sha256)?(?:\\.part)?\$',
      );
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is File && pattern.hasMatch(entity.uri.pathSegments.last)) {
          await _removeIfPresent(entity);
        }
      }
    } finally {
      _deleting = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    cancel();
    if (_ownsClient) _client.close();
    super.dispose();
  }
}
