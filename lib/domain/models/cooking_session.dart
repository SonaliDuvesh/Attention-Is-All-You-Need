import 'dart:convert';

import 'cooking_stage.dart';

enum CookingSessionStatus {
  running,
  paused,
  awaitingAck,
  completed,
  cancelled,
}

class CookingSession {
  const CookingSession({
    required this.id,
    required this.dishName,
    required this.originalPrompt,
    required this.quantity,
    required this.method,
    required this.stages,
    required this.totalDurationSeconds,
    required this.remainingSecondsAtPause,
    required this.status,
    required this.createdAtMs,
    required this.completionMessage,
    this.targetEndTimeMs,
    this.completedAtMs,
    this.requiresAttention = false,
    this.safetyWarnings = const [],
    this.uncertaintyNote = '',
    this.lastTriggeredStageIndex = -1,
    this.escalatedCount = 0,
    this.lastAlertTimeMs,
  });

  final String id;
  final String dishName;
  final String originalPrompt;
  final String quantity;
  final String method;
  final List<CookingStage> stages;
  final int totalDurationSeconds;

  final int remainingSecondsAtPause;

  final int? targetEndTimeMs;

  final CookingSessionStatus status;
  final int createdAtMs;
  final int? completedAtMs;
  final String completionMessage;
  final bool requiresAttention;
  final List<String> safetyWarnings;
  final String uncertaintyNote;

  final int lastTriggeredStageIndex;

  final int escalatedCount;
  final int? lastAlertTimeMs;

  int computeRemainingSeconds([DateTime? now]) {
    if (status == CookingSessionStatus.completed ||
        status == CookingSessionStatus.cancelled ||
        status == CookingSessionStatus.awaitingAck) {
      return 0;
    }
    if (status == CookingSessionStatus.paused || targetEndTimeMs == null) {
      return remainingSecondsAtPause.clamp(0, totalDurationSeconds + 86400);
    }
    final currentMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    final diffSeconds = ((targetEndTimeMs! - currentMs) / 1000).ceil();
    return diffSeconds < 0 ? 0 : diffSeconds;
  }

  int computeElapsedSeconds([DateTime? now]) {
    final remaining = computeRemainingSeconds(now);
    final elapsed = totalDurationSeconds - remaining;
    return elapsed < 0 ? 0 : elapsed;
  }

  int computeCurrentStageIndex([DateTime? now]) {
    if (stages.isEmpty) return 0;
    final elapsed = computeElapsedSeconds(now);
    int cumulative = 0;
    for (int i = 0; i < stages.length; i++) {
      cumulative += stages[i].durationSeconds;
      if (elapsed < cumulative) {
        return i;
      }
    }
    return stages.length - 1;
  }

  int computeCurrentStageRemainingSeconds([DateTime? now]) {
    if (stages.isEmpty) return computeRemainingSeconds(now);
    final elapsed = computeElapsedSeconds(now);
    int cumulative = 0;
    for (final stage in stages) {
      cumulative += stage.durationSeconds;
      if (elapsed < cumulative) {
        return cumulative - elapsed;
      }
    }
    return 0;
  }

  double computeProgress([DateTime? now]) {
    if (totalDurationSeconds <= 0) return 1.0;
    final elapsed = computeElapsedSeconds(now);
    return (elapsed / totalDurationSeconds).clamp(0.0, 1.0);
  }

  bool get isActive =>
      status == CookingSessionStatus.running ||
      status == CookingSessionStatus.paused ||
      status == CookingSessionStatus.awaitingAck;

  CookingSession copyWith({
    String? id,
    String? dishName,
    String? originalPrompt,
    String? quantity,
    String? method,
    List<CookingStage>? stages,
    int? totalDurationSeconds,
    int? remainingSecondsAtPause,
    int? Function()? targetEndTimeMs,
    CookingSessionStatus? status,
    int? createdAtMs,
    int? Function()? completedAtMs,
    String? completionMessage,
    bool? requiresAttention,
    List<String>? safetyWarnings,
    String? uncertaintyNote,
    int? lastTriggeredStageIndex,
    int? escalatedCount,
    int? Function()? lastAlertTimeMs,
  }) {
    return CookingSession(
      id: id ?? this.id,
      dishName: dishName ?? this.dishName,
      originalPrompt: originalPrompt ?? this.originalPrompt,
      quantity: quantity ?? this.quantity,
      method: method ?? this.method,
      stages: stages ?? this.stages,
      totalDurationSeconds: totalDurationSeconds ?? this.totalDurationSeconds,
      remainingSecondsAtPause:
          remainingSecondsAtPause ?? this.remainingSecondsAtPause,
      targetEndTimeMs:
          targetEndTimeMs != null ? targetEndTimeMs() : this.targetEndTimeMs,
      status: status ?? this.status,
      createdAtMs: createdAtMs ?? this.createdAtMs,
      completedAtMs:
          completedAtMs != null ? completedAtMs() : this.completedAtMs,
      completionMessage: completionMessage ?? this.completionMessage,
      requiresAttention: requiresAttention ?? this.requiresAttention,
      safetyWarnings: safetyWarnings ?? this.safetyWarnings,
      uncertaintyNote: uncertaintyNote ?? this.uncertaintyNote,
      lastTriggeredStageIndex:
          lastTriggeredStageIndex ?? this.lastTriggeredStageIndex,
      escalatedCount: escalatedCount ?? this.escalatedCount,
      lastAlertTimeMs:
          lastAlertTimeMs != null ? lastAlertTimeMs() : this.lastAlertTimeMs,
    );
  }

  Map<String, dynamic> toDbMap() {
    return {
      'id': id,
      'dishName': dishName,
      'originalPrompt': originalPrompt,
      'quantity': quantity,
      'method': method,
      'stagesJson': jsonEncode(stages.map((s) => s.toMap()).toList()),
      'totalDurationSeconds': totalDurationSeconds,
      'remainingSecondsAtPause': remainingSecondsAtPause,
      'targetEndTimeMs': targetEndTimeMs,
      'status': status.name,
      'createdAtMs': createdAtMs,
      'completedAtMs': completedAtMs,
      'completionMessage': completionMessage,
      'requiresAttention': requiresAttention ? 1 : 0,
      'safetyWarningsJson': jsonEncode(safetyWarnings),
      'uncertaintyNote': uncertaintyNote,
      'lastTriggeredStageIndex': lastTriggeredStageIndex,
      'escalatedCount': escalatedCount,
      'lastAlertTimeMs': lastAlertTimeMs,
    };
  }

  factory CookingSession.fromDbMap(Map<String, dynamic> map) {
    final stagesList = (jsonDecode(map['stagesJson'] as String? ?? '[]')
            as List<dynamic>)
        .map((e) => CookingStage.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();

    final warningsList =
        (jsonDecode(map['safetyWarningsJson'] as String? ?? '[]')
                as List<dynamic>)
            .map((e) => e.toString())
            .toList();

    final statusName = map['status'] as String? ?? 'paused';
    final status = CookingSessionStatus.values.firstWhere(
      (e) => e.name == statusName,
      orElse: () => CookingSessionStatus.paused,
    );

    return CookingSession(
      id: map['id'] as String,
      dishName: map['dishName'] as String? ?? 'Dish',
      originalPrompt: map['originalPrompt'] as String? ?? '',
      quantity: map['quantity'] as String? ?? 'Standard serving',
      method: map['method'] as String? ?? 'Cooking',
      stages: stagesList,
      totalDurationSeconds: (map['totalDurationSeconds'] as num?)?.toInt() ?? 0,
      remainingSecondsAtPause:
          (map['remainingSecondsAtPause'] as num?)?.toInt() ?? 0,
      targetEndTimeMs: (map['targetEndTimeMs'] as num?)?.toInt(),
      status: status,
      createdAtMs: (map['createdAtMs'] as num?)?.toInt() ?? 0,
      completedAtMs: (map['completedAtMs'] as num?)?.toInt(),
      completionMessage:
          map['completionMessage'] as String? ?? 'Your dish is ready!',
      requiresAttention: (map['requiresAttention'] as num?)?.toInt() == 1,
      safetyWarnings: warningsList,
      uncertaintyNote: map['uncertaintyNote'] as String? ?? '',
      lastTriggeredStageIndex:
          (map['lastTriggeredStageIndex'] as num?)?.toInt() ?? -1,
      escalatedCount: (map['escalatedCount'] as num?)?.toInt() ?? 0,
      lastAlertTimeMs: (map['lastAlertTimeMs'] as num?)?.toInt(),
    );
  }
}
