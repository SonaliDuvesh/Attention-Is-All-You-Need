import 'package:flutter/foundation.dart';

import 'package:smart_kitchen_alarm/data/models/ai_cooking_response.dart';
import 'package:smart_kitchen_alarm/data/repositories/cooking_repository.dart';
import 'package:smart_kitchen_alarm/data/repositories/settings_repository.dart';
import 'package:smart_kitchen_alarm/data/services/ai_cooking_service.dart';
import 'package:smart_kitchen_alarm/data/services/voice_service.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_session.dart';

class HomeViewModel extends ChangeNotifier {
  HomeViewModel({
    required CookingRepository cookingRepository,
    required AiCookingService aiService,
    required SettingsRepository settingsRepository,
    required VoiceService voiceService,
  })  : _cookingRepo = cookingRepository,
        _aiService = aiService,
        _settingsRepo = settingsRepository,
        _voiceService = voiceService {
    _cookingRepo.addListener(_onRepoChanged);
  }

  final CookingRepository _cookingRepo;
  final AiCookingService _aiService;
  final SettingsRepository _settingsRepo;
  final VoiceService _voiceService;

  bool _isInterpreting = false;
  bool get isInterpreting => _isInterpreting;

  bool _isListening = false;
  bool get isListening => _isListening;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  String? _voiceBannerMessage;
  String? get voiceBannerMessage => _voiceBannerMessage;

  AiCookingResponse? _pendingClarification;
  AiCookingResponse? get pendingClarification => _pendingClarification;

  String _pendingPrompt = '';
  String get pendingPrompt => _pendingPrompt;

  AiCookingResponse? _pendingConfirmation;
  AiCookingResponse? get pendingConfirmation => _pendingConfirmation;

  List<CookingSession> get activeSessions => _cookingRepo.activeSessions;

  void _onRepoChanged() {
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }

  void clearVoiceBanner() {
    _voiceBannerMessage = null;
    notifyListeners();
  }

  void dismissClarification() {
    _pendingClarification = null;
    notifyListeners();
  }

  void dismissConfirmation() {
    _pendingConfirmation = null;
    notifyListeners();
  }

  Future<void> submitInstruction(
    String instruction, {
    String? clarificationAnswer,
  }) async {
    final trimmed = instruction.trim();
    if (trimmed.isEmpty) {
      _errorMessage = 'Describe what you are cooking first.';
      notifyListeners();
      return;
    }

    _isInterpreting = true;
    _errorMessage = null;
    _pendingClarification = null;
    notifyListeners();

    try {
      final response = await _aiService.interpretInstruction(
        instruction: trimmed,
        settings: _settingsRepo.current,
        clarificationContext: clarificationAnswer,
      );

      _pendingPrompt = trimmed;
      if (response.needsClarification && clarificationAnswer == null) {
        _pendingClarification = response;
      } else {
        _pendingConfirmation = response;
      }
    } catch (e) {
      _errorMessage = 'Could not interpret cooking instruction: $e';
    } finally {
      _isInterpreting = false;
      notifyListeners();
    }
  }

  Future<CookingSession?> confirmAndStart({int? overrideMinutes}) async {
    final resp = _pendingConfirmation;
    if (resp == null) return null;
    _pendingConfirmation = null;
    notifyListeners();

    return _cookingRepo.startSessionFromAi(
      response: resp,
      originalPrompt: _pendingPrompt,
      overrideTotalMinutes: overrideMinutes,
    );
  }

  Future<void> toggleVoiceListening({
    required void Function(String recognizedText) onTextUpdate,
    bool commandMode = false,
  }) async {
    if (_isListening) {
      await _voiceService.stopListening();
      _isListening = false;
      notifyListeners();
      return;
    }

    _errorMessage = null;
    _voiceBannerMessage = null;
    try {
      _isListening = true;
      notifyListeners();

      await _voiceService.startListening(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
            notifyListeners();
          }
        },
        onResult: (text, isFinal) async {
          if (!commandMode) {
            onTextUpdate(text);
          }
          if (isFinal && text.trim().isNotEmpty) {
            _isListening = false;
            if (commandMode) {
              final handled = await _cookingRepo.handleVoiceCommand(text);
              _voiceBannerMessage = handled ??
                  'Did not recognize command "$text". Try "pause rice" or "check timers".';
            }
            notifyListeners();
          }
        },
      );
    } catch (e) {
      _isListening = false;
      _errorMessage =
          'Microphone unavailable. Please grant microphone permission.';
      notifyListeners();
    }
  }

  Future<void> pauseSession(String id) => _cookingRepo.pauseSession(id);
  Future<void> resumeSession(String id) => _cookingRepo.resumeSession(id);
  Future<void> acknowledgeSession(String id) =>
      _cookingRepo.acknowledgeSession(id);
  Future<void> snoozeSession(String id, Duration duration) =>
      _cookingRepo.snoozeSession(id, duration);
  Future<void> cancelSession(String id) => _cookingRepo.cancelSession(id);

  @override
  void dispose() {
    _cookingRepo.removeListener(_onRepoChanged);
    super.dispose();
  }
}
