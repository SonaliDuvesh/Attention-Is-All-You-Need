import 'package:speech_to_text/speech_to_text.dart';

class VoiceService {
  VoiceService() : _speech = SpeechToText();

  final SpeechToText _speech;
  bool _available = false;

  bool get isListening => _speech.isListening;

  Future<bool> ensureInitialized() async {
    if (_available) return true;
    _available = await _speech.initialize();
    return _available;
  }

  Future<void> startListening({
    required void Function(String text, bool isFinal) onResult,
    void Function(String status)? onStatus,
  }) async {
    final ok = await ensureInitialized();
    if (!ok) {
      throw StateError(
          'Microphone permission or speech recognition unavailable.');
    }
    if (onStatus != null) {
      _speech.statusListener = onStatus;
    }
    await _speech.listen(
      onResult: (result) {
        onResult(result.recognizedWords, result.finalResult);
      },
      listenOptions: SpeechListenOptions(
        listenFor: const Duration(seconds: 25),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        cancelOnError: true,
      ),
    );
  }

  Future<void> stopListening() async {
    if (_speech.isListening) {
      await _speech.stop();
    }
  }
}
