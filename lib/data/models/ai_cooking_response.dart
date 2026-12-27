import '../../domain/models/cooking_stage.dart';

class AiCookingResponse {
  const AiCookingResponse({
    required this.dish,
    required this.quantity,
    required this.method,
    required this.estimatedTotalMinutes,
    required this.stages,
    required this.completionMessage,
    required this.requiresAttention,
    this.needsClarification = false,
    this.clarificationQuestions = const [],
    this.safetyWarnings = const [],
    this.uncertaintyNote = '',
  });

  final String dish;
  final String quantity;
  final String method;
  final int estimatedTotalMinutes;
  final List<CookingStage> stages;
  final String completionMessage;
  final bool requiresAttention;
  final bool needsClarification;
  final List<String> clarificationQuestions;
  final List<String> safetyWarnings;
  final String uncertaintyNote;

  factory AiCookingResponse.fromJson(Map<String, dynamic> json) {
    final dish = (json['dish'] as String?)?.trim();
    if (dish == null || dish.isEmpty) {
      throw const FormatException('Missing required field: "dish"');
    }

    final rawTotal = (json['estimated_total_minutes'] as num?)?.toDouble();
    if (rawTotal == null || rawTotal <= 0) {
      throw const FormatException(
        'Invalid or missing "estimated_total_minutes"',
      );
    }

    final rawStages = json['stages'] as List<dynamic>? ?? [];
    final parsedStages = <CookingStage>[];

    for (final item in rawStages) {
      if (item is! Map<String, dynamic>) continue;
      final name = (item['name'] as String?)?.trim() ?? 'Cooking';
      final durMin = (item['duration_minutes'] as num?)?.toDouble() ?? 1.0;
      final durSec = (durMin * 60).round().clamp(15, 21600);
      final notif = (item['notification'] as String?)?.trim() ?? '$dish: $name';
      final attn = item['requires_attention'] as bool? ?? false;
      parsedStages.add(
        CookingStage(
          name: name,
          durationSeconds: durSec,
          notificationMessage: notif,
          requiresAttention: attn,
        ),
      );
    }

    final totalMinutes = rawTotal.round().clamp(1, 360);
    if (parsedStages.isEmpty) {
      parsedStages.add(
        CookingStage(
          name: 'Cooking',
          durationSeconds: totalMinutes * 60,
          notificationMessage: 'Your $dish is ready!',
          requiresAttention: json['requires_attention'] as bool? ?? false,
        ),
      );
    }

    final clarificationList =
        (json['clarification_questions'] as List<dynamic>? ?? [])
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList();

    final warningsList = (json['safety_warnings'] as List<dynamic>? ?? [])
        .map((e) => e.toString().trim())
        .where((e) => e.isNotEmpty)
        .toList();

    return AiCookingResponse(
      dish: dish,
      quantity: (json['quantity'] as String?)?.trim().isNotEmpty == true
          ? (json['quantity'] as String).trim()
          : 'Standard serving',
      method: (json['method'] as String?)?.trim().isNotEmpty == true
          ? (json['method'] as String).trim()
          : 'Stovetop cooking',
      estimatedTotalMinutes: totalMinutes,
      stages: parsedStages,
      completionMessage:
          (json['completion_message'] as String?)?.trim().isNotEmpty == true
              ? (json['completion_message'] as String).trim()
              : 'Your ${dish.toLowerCase()} is ready!',
      requiresAttention: json['requires_attention'] as bool? ?? false,
      needsClarification:
          json['needs_clarification'] as bool? ?? clarificationList.isNotEmpty,
      clarificationQuestions: clarificationList,
      safetyWarnings: warningsList,
      uncertaintyNote: (json['uncertainty_note'] as String?)?.trim() ??
          'Estimated time - please check food readiness before serving.',
    );
  }
}
