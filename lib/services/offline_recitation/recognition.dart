import 'arabic_text.dart';

final _transcriptLetter = RegExp(r'\p{L}', unicode: true);
final _arabicScript = RegExp(r'\p{Script=Arabic}', unicode: true);

RecognitionResult whisperTranscript(String text, String model) {
  final transcript = text.trim();
  if (transcript.isEmpty) {
    return RecognitionResult(text: '', model: model, reason: 'emptyTranscript');
  }
  final letters = _transcriptLetter.allMatches(transcript);
  if (arabicWords(transcript).isEmpty ||
      letters.any((match) => !_arabicScript.hasMatch(match.group(0)!))) {
    return RecognitionResult(
      text: '',
      model: model,
      reason: 'unexpectedScript',
    );
  }
  return RecognitionResult(text: transcript, model: model);
}

class RecognitionResult {
  const RecognitionResult({
    required this.text,
    required this.model,
    this.reason,
    this.qualityValidated = false,
  });
  final String text, model;
  final String? reason;
  // Production Whisper Tiny has no calibrated Quran confidence profile.
  final bool qualityValidated;
}
