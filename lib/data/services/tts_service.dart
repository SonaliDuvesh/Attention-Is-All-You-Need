import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';

class TtsService {
  TtsService() : _tts = FlutterTts();

  final FlutterTts _tts;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    await _tts.setLanguage('en-US');

    await _tts.setSpeechRate(kIsWeb ? 1.0 : 0.56);
    await _tts.setPitch(1.0);
    await _tts.awaitSpeakCompletion(false);
    _initialized = true;
  }

  Future<void> speak(String message, {double volume = 0.9}) async {
    await init();
    await _tts.setVolume(volume.clamp(0.0, 1.0));
    await _tts.stop();
    await _tts.speak(message);
  }

  Future<void> stop() async {
    await _tts.stop();
  }
}
