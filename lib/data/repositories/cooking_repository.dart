import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:uuid/uuid.dart';

import '../../domain/models/cooking_session.dart';
import '../../domain/models/cooking_stage.dart';
import '../models/ai_cooking_response.dart';
import '../services/database_service.dart';
import '../services/notification_service.dart';
import '../services/tts_service.dart';
import 'settings_repository.dart';

class CookingRepository extends ChangeNotifier {
  CookingRepository({
    required DatabaseService databaseService,
    required NotificationService notificationService,
    required TtsService ttsService,
    required SettingsRepository settingsRepository,
  })  : _db = databaseService,
        _notifications = notificationService,
        _tts = ttsService,
        _settings = settingsRepository;

  final DatabaseService _db;
  final NotificationService _notifications;
  final TtsService _tts;
  final SettingsRepository _settings;
  final _uuid = const Uuid();

  List<CookingSession> _activeSessions = [];
  List<CookingSession> get activeSessions => List.unmodifiable(_activeSessions);

  Timer? _ticker;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;
    _initialized = true;

    await _notifications.init(onNotificationAction: _onNotificationAction);
    _activeSessions = await _db.getActiveSessions();
    await _reconcileOnStartup();
    _startTicker();
    notifyListeners();
  }

  Future<void> _reconcileOnStartup() async {
    final now = DateTime.now();
    for (int i = 0; i < _activeSessions.length; i++) {
      final session = _activeSessions[i];
      if (session.status == CookingSessionStatus.running) {
        final remaining = session.computeRemainingSeconds(now);
        if (remaining <= 0) {
          final updated = session.copyWith(
            status: CookingSessionStatus.awaitingAck,
            remainingSecondsAtPause: 0,
            targetEndTimeMs: () => null,
            lastAlertTimeMs: () => now.millisecondsSinceEpoch,
          );
          _activeSessions[i] = updated;
          await _db.upsertSession(updated);
          await _triggerAlert(updated, isCompletion: true);
        } else {
          await _notifications.scheduleSessionNotifications(session);
        }
      }
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      _onTick();
    });
  }

  Future<void> _onTick() async {
    if (_activeSessions.isEmpty) return;

    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final appSettings = _settings.current;
    bool changed = false;

    for (int i = 0; i < _activeSessions.length; i++) {
      final session = _activeSessions[i];

      if (session.status == CookingSessionStatus.running) {
        final remaining = session.computeRemainingSeconds(now);
        if (remaining <= 0) {
          final completed = session.copyWith(
            status: CookingSessionStatus.awaitingAck,
            remainingSecondsAtPause: 0,
            targetEndTimeMs: () => null,
            lastAlertTimeMs: () => nowMs,
            escalatedCount: 0,
          );
          _activeSessions[i] = completed;
          changed = true;
          await _db.upsertSession(completed);
          await _triggerAlert(completed, isCompletion: true);
          continue;
        }

        final stageIdx = session.computeCurrentStageIndex(now);
        if (stageIdx > session.lastTriggeredStageIndex && stageIdx > 0) {
          final previousStage = session.stages[stageIdx - 1];
          final updated = session.copyWith(lastTriggeredStageIndex: stageIdx);
          _activeSessions[i] = updated;
          changed = true;
          await _db.upsertSession(updated);
          await _triggerStageAnnouncement(updated, previousStage);
        }
      } else if (session.status == CookingSessionStatus.awaitingAck) {
        final lastAlert = session.lastAlertTimeMs ?? 0;
        final intervalMs = appSettings.repeatAlarmIntervalSeconds * 1000;
        if (session.escalatedCount < appSettings.maxEscalationRepeats &&
            nowMs - lastAlert >= intervalMs) {
          final escalated = session.copyWith(
            escalatedCount: session.escalatedCount + 1,
            lastAlertTimeMs: () => nowMs,
          );
          _activeSessions[i] = escalated;
          changed = true;
          await _db.upsertSession(escalated);
          await _triggerAlert(escalated,
              isCompletion: true, isEscalation: true);
        }
      }
    }

    if (changed ||
        _activeSessions.any((s) => s.status == CookingSessionStatus.running)) {
      notifyListeners();
    }
  }

  Future<void> _triggerStageAnnouncement(
    CookingSession session,
    CookingStage completedStage,
  ) async {
    final settings = _settings.current;
    if (settings.voiceNotificationsEnabled) {
      await _tts.speak(
        completedStage.notificationMessage,
        volume: settings.alertVolume,
      );
    }
    await _notifications.showImmediateAlert(
      sessionId: session.id,
      title: '${session.dishName} • ${completedStage.name}',
      body: completedStage.notificationMessage,
      isAlarm: false,
    );
  }

  Future<void> _triggerAlert(
    CookingSession session, {
    bool isCompletion = true,
    bool isEscalation = false,
  }) async {
    final settings = _settings.current;
    final prefix = isEscalation ? 'Reminder: ' : '';
    final message = '$prefix${session.completionMessage}';

    if (settings.voiceNotificationsEnabled) {
      await _tts.speak(message, volume: settings.alertVolume);
    }
    await _notifications.showImmediateAlert(
      sessionId: session.id,
      title: isEscalation
          ? 'Reminder: ${session.dishName} is waiting'
          : '${session.dishName} is ready!',
      body: session.completionMessage,
      isAlarm: isCompletion,
    );
  }

  void _onNotificationAction(String sessionId, String? actionId) {
    if (actionId == 'snooze_2m') {
      snoozeSession(sessionId, const Duration(minutes: 2));
    } else if (actionId == 'stop_alarm') {
      acknowledgeSession(sessionId);
    }
  }

  Future<CookingSession> startSessionFromAi({
    required AiCookingResponse response,
    required String originalPrompt,
    int? overrideTotalMinutes,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final baseTotalSec = response.stages.fold<int>(
      0,
      (sum, s) => sum + s.durationSeconds,
    );
    final targetTotalSec = overrideTotalMinutes != null
        ? (overrideTotalMinutes * 60).clamp(60, 21600)
        : (baseTotalSec > 0
            ? baseTotalSec
            : response.estimatedTotalMinutes * 60);

    final scaledStages = _scaleStages(response.stages, targetTotalSec);

    final session = CookingSession(
      id: _uuid.v4(),
      dishName: response.dish,
      originalPrompt: originalPrompt,
      quantity: response.quantity,
      method: response.method,
      stages: scaledStages,
      totalDurationSeconds: targetTotalSec,
      remainingSecondsAtPause: targetTotalSec,
      targetEndTimeMs: nowMs + (targetTotalSec * 1000),
      status: CookingSessionStatus.running,
      createdAtMs: nowMs,
      completionMessage: response.completionMessage,
      requiresAttention: response.requiresAttention,
      safetyWarnings: response.safetyWarnings,
      uncertaintyNote: response.uncertaintyNote,
      lastTriggeredStageIndex: 0,
    );

    _activeSessions = [..._activeSessions, session];
    await _db.upsertSession(session);
    await _notifications.scheduleSessionNotifications(session);

    if (_settings.current.voiceNotificationsEnabled) {
      final mins = (targetTotalSec / 60).round();
      await _tts.speak(
        'Started timer for ${session.dishName}, estimated $mins minutes.',
        volume: _settings.current.alertVolume,
      );
    }

    notifyListeners();
    return session;
  }

  List<CookingStage> _scaleStages(
    List<CookingStage> stages,
    int targetTotalSec,
  ) {
    if (stages.isEmpty) {
      return [
        CookingStage(
          name: 'Cooking',
          durationSeconds: targetTotalSec,
          notificationMessage: 'Cooking time complete!',
        ),
      ];
    }
    final currentSum = stages.fold<int>(0, (sum, s) => sum + s.durationSeconds);
    if (currentSum == targetTotalSec || currentSum <= 0) return stages;

    final ratio = targetTotalSec / currentSum;
    final scaled = <CookingStage>[];
    int allocated = 0;
    for (int i = 0; i < stages.length; i++) {
      final isLast = i == stages.length - 1;
      final dur = isLast
          ? (targetTotalSec - allocated).clamp(15, targetTotalSec)
          : (stages[i].durationSeconds * ratio)
              .round()
              .clamp(15, targetTotalSec);
      allocated += dur;
      scaled.add(stages[i].copyWith(durationSeconds: dur));
    }
    return scaled;
  }

  Future<void> pauseSession(String sessionId) async {
    final idx = _activeSessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return;
    final session = _activeSessions[idx];
    if (session.status != CookingSessionStatus.running) return;

    final remaining = session.computeRemainingSeconds();
    final updated = session.copyWith(
      status: CookingSessionStatus.paused,
      remainingSecondsAtPause: remaining,
      targetEndTimeMs: () => null,
    );
    _activeSessions[idx] = updated;
    await _db.upsertSession(updated);
    await _notifications.cancelSessionNotifications(updated);
    notifyListeners();
  }

  Future<void> resumeSession(String sessionId) async {
    final idx = _activeSessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return;
    final session = _activeSessions[idx];
    if (session.status != CookingSessionStatus.paused) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final updated = session.copyWith(
      status: CookingSessionStatus.running,
      targetEndTimeMs: () => nowMs + (session.remainingSecondsAtPause * 1000),
    );
    _activeSessions[idx] = updated;
    await _db.upsertSession(updated);
    await _notifications.scheduleSessionNotifications(updated);
    notifyListeners();
  }

  Future<void> adjustRemainingTime(String sessionId, int deltaSeconds) async {
    final idx = _activeSessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return;
    final session = _activeSessions[idx];
    if (session.status != CookingSessionStatus.running &&
        session.status != CookingSessionStatus.paused) {
      return;
    }

    final currentRemaining = session.computeRemainingSeconds();
    final nextRemaining = (currentRemaining + deltaSeconds).clamp(15, 21600);
    final newTotal = (session.totalDurationSeconds + deltaSeconds)
        .clamp(nextRemaining, 21600);
    final nowMs = DateTime.now().millisecondsSinceEpoch;

    final updated = session.copyWith(
      totalDurationSeconds: newTotal,
      remainingSecondsAtPause: nextRemaining,
      targetEndTimeMs: session.status == CookingSessionStatus.running
          ? () => nowMs + (nextRemaining * 1000)
          : () => null,
    );

    _activeSessions[idx] = updated;
    await _db.upsertSession(updated);
    if (updated.status == CookingSessionStatus.running) {
      await _notifications.scheduleSessionNotifications(updated);
    }
    notifyListeners();
  }

  Future<void> acknowledgeSession(String sessionId) async {
    final idx = _activeSessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return;
    final session = _activeSessions[idx];

    await _tts.stop();
    await _notifications.cancelSessionNotifications(session);

    final completed = session.copyWith(
      status: CookingSessionStatus.completed,
      completedAtMs: () => DateTime.now().millisecondsSinceEpoch,
      targetEndTimeMs: () => null,
      remainingSecondsAtPause: 0,
    );
    _activeSessions.removeAt(idx);
    await _db.upsertSession(completed);
    notifyListeners();
  }

  Future<void> snoozeSession(String sessionId, Duration duration) async {
    final idx = _activeSessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return;
    final session = _activeSessions[idx];

    await _tts.stop();
    await _notifications.cancelSessionNotifications(session);

    final snoozeSec = duration.inSeconds;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final updated = session.copyWith(
      status: CookingSessionStatus.running,
      remainingSecondsAtPause: snoozeSec,
      targetEndTimeMs: () => nowMs + (snoozeSec * 1000),
      escalatedCount: 0,
      lastAlertTimeMs: () => null,
    );
    _activeSessions[idx] = updated;
    await _db.upsertSession(updated);
    await _notifications.scheduleSessionNotifications(updated);
    notifyListeners();
  }

  Future<void> cancelSession(String sessionId) async {
    final idx = _activeSessions.indexWhere((s) => s.id == sessionId);
    if (idx == -1) return;
    final session = _activeSessions[idx];

    await _tts.stop();
    await _notifications.cancelSessionNotifications(session);

    final cancelled = session.copyWith(
      status: CookingSessionStatus.cancelled,
      completedAtMs: () => DateTime.now().millisecondsSinceEpoch,
      targetEndTimeMs: () => null,
    );
    _activeSessions.removeAt(idx);
    await _db.upsertSession(cancelled);
    notifyListeners();
  }

  Future<List<CookingSession>> getHistory() => _db.getHistorySessions();

  Future<void> deleteHistoryItem(String id) => _db.deleteSession(id);

  Future<void> clearHistory() => _db.clearHistory();

  Future<String?> handleVoiceCommand(String spokenText) async {
    final lower = spokenText.toLowerCase().trim();

    if (lower.contains('check timer') ||
        lower.contains('status') ||
        lower.contains('how much time')) {
      if (_activeSessions.isEmpty) {
        const msg = 'You have no active cooking timers.';
        if (_settings.current.voiceNotificationsEnabled) {
          await _tts.speak(msg, volume: _settings.current.alertVolume);
        }
        return msg;
      }
      final parts = _activeSessions.map((s) {
        final rem = s.computeRemainingSeconds();
        final mins = (rem / 60).ceil();
        return s.status == CookingSessionStatus.awaitingAck
            ? '${s.dishName} is ready'
            : '${s.dishName} has $mins minutes remaining';
      }).join('. ');
      if (_settings.current.voiceNotificationsEnabled) {
        await _tts.speak(parts, volume: _settings.current.alertVolume);
      }
      return parts;
    }

    if (lower.startsWith('stop') || lower.startsWith('acknowledge')) {
      final target = _matchSessionByName(lower) ??
          _activeSessions
              .where((s) => s.status == CookingSessionStatus.awaitingAck)
              .firstOrNull;
      if (target != null) {
        await acknowledgeSession(target.id);
        return 'Stopped alarm for ${target.dishName}.';
      }
    }

    if (lower.startsWith('pause ')) {
      final target = _matchSessionByName(lower);
      if (target != null) {
        await pauseSession(target.id);
        return 'Paused ${target.dishName}.';
      }
    }

    if (lower.startsWith('resume ') || lower.startsWith('continue ')) {
      final target = _matchSessionByName(lower);
      if (target != null) {
        await resumeSession(target.id);
        return 'Resumed ${target.dishName}.';
      }
    }

    if (lower.startsWith('cancel ')) {
      final target = _matchSessionByName(lower);
      if (target != null) {
        await cancelSession(target.id);
        return 'Cancelled ${target.dishName}.';
      }
    }

    return null;
  }

  CookingSession? _matchSessionByName(String lower) {
    for (final s in _activeSessions) {
      if (lower.contains(s.dishName.toLowerCase())) {
        return s;
      }
    }
    return null;
  }

  CookingSession? findById(String id) {
    return _activeSessions.where((s) => s.id == id).firstOrNull;
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }
}
