import 'dart:math';
import 'dart:io';
import 'dart:typed_data';

import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import 'recognition.dart';

const offlineModelId = 'whisper-tiny-int8-sherpa-2024-07-13';
const _sampleRate = 16000;

Float32List? _readMonoPcm16(String path) {
  final file = File(path);
  if (!file.existsSync()) return null;
  final input = file.openSync();
  try {
    final length = input.lengthSync();
    if (length < 44 || length > 1024 * 1024) return null;
    final bytes = input.readSync(length);
    if (bytes.length != length) return null;
    final data = ByteData.sublistView(bytes);
    int uint32(int offset) => data.getUint32(offset, Endian.little);
    int uint16(int offset) => data.getUint16(offset, Endian.little);
    bool tag(int offset, String value) =>
        String.fromCharCodes(bytes, offset, offset + 4) == value;

    if (!tag(0, 'RIFF') || !tag(8, 'WAVE') || uint32(4) + 8 != length) {
      return null;
    }
    var hasFormat = false;
    int? audioStart, audioSize;
    for (var offset = 12; offset + 8 <= length;) {
      final size = uint32(offset + 4);
      final start = offset + 8;
      final next = start + size + (size.isOdd ? 1 : 0);
      if (next > length) return null;
      if (tag(offset, 'fmt ')) {
        if (hasFormat ||
            size < 16 ||
            uint16(start) != 1 ||
            uint16(start + 2) != 1 ||
            uint32(start + 4) != _sampleRate ||
            uint32(start + 8) != _sampleRate * 2 ||
            uint16(start + 12) != 2 ||
            uint16(start + 14) != 16) {
          return null;
        }
        hasFormat = true;
      } else if (tag(offset, 'data')) {
        if (audioStart != null) return null;
        audioStart = start;
        audioSize = size;
      }
      offset = next;
    }
    if (!hasFormat ||
        audioStart == null ||
        audioSize == null ||
        audioSize.isOdd ||
        audioSize < 22400 ||
        audioSize > 672000) {
      return null;
    }
    final samples = Float32List(audioSize ~/ 2);
    for (var i = 0; i < samples.length; i++) {
      samples[i] = data.getInt16(audioStart + i * 2, Endian.little) / 32768;
    }
    return samples;
  } finally {
    input.closeSync();
  }
}

/// Runs inside an isolate, never on the Flutter UI thread. No HTTP client.
RecognitionResult recognizeWhisper(String directory, String wavPath) {
  final samples = _readMonoPcm16(wavPath);
  if (samples == null) {
    return const RecognitionResult(
      text: '',
      model: offlineModelId,
      reason: 'invalidAudio',
    );
  }
  var energy = 0.0, clipped = 0;
  for (final sample in samples) {
    energy += sample * sample;
    if (sample.abs() > 0.98) clipped++;
  }
  if (sqrt(energy / samples.length) < 0.008) {
    return const RecognitionResult(
      text: '',
      model: offlineModelId,
      reason: 'silence',
    );
  }
  if (clipped / samples.length > 0.1) {
    return const RecognitionResult(
      text: '',
      model: offlineModelId,
      reason: 'clipped',
    );
  }
  sherpa.initBindings();
  final recognizer = sherpa.OfflineRecognizer(
    sherpa.OfflineRecognizerConfig(
      model: sherpa.OfflineModelConfig(
        whisper: sherpa.OfflineWhisperModelConfig(
          encoder: '$directory/tiny-encoder.int8.onnx',
          decoder: '$directory/tiny-decoder.int8.onnx',
          language: 'ar',
          task: 'transcribe',
        ),
        tokens: '$directory/tiny-tokens.txt',
        modelType: 'whisper',
        numThreads: 2,
        debug: false,
      ),
    ),
  );
  sherpa.OfflineStream? stream;
  try {
    stream = recognizer.createStream();
    stream.acceptWaveform(samples: samples, sampleRate: _sampleRate);
    recognizer.decode(stream);
    final result = recognizer.getResult(stream);
    return whisperTranscript(result.text, offlineModelId);
  } finally {
    stream?.free();
    recognizer.free();
  }
}
