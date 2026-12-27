import 'package:flutter_test/flutter_test.dart';
import 'package:smart_kitchen_alarm/data/models/ai_cooking_response.dart';
import 'package:smart_kitchen_alarm/data/services/ai_cooking_service.dart';
import 'package:smart_kitchen_alarm/domain/models/app_settings.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_session.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_stage.dart';
import 'package:smart_kitchen_alarm/ui/core/time_formatter.dart';

void main() {
  group('AiCookingResponse.fromJson', () {
    test('parses valid structured AI JSON', () {
      final resp = AiCookingResponse.fromJson({
        'dish': 'Rice',
        'quantity': '2 bowls',
        'method': 'Boiling',
        'estimated_total_minutes': 20,
        'stages': [
          {
            'name': 'Boiling',
            'duration_minutes': 12,
            'notification': 'Your rice is boiling.',
          },
          {
            'name': 'Simmering',
            'duration_minutes': 8,
            'notification': 'Your rice is ready!',
          },
        ],
        'completion_message': 'Your rice is ready!',
        'requires_attention': true,
      });

      expect(resp.dish, 'Rice');
      expect(resp.quantity, '2 bowls');
      expect(resp.estimatedTotalMinutes, 20);
      expect(resp.stages.length, 2);
      expect(resp.stages.first.durationSeconds, 720);
      expect(resp.requiresAttention, isTrue);
    });

    test('throws FormatException when dish is missing', () {
      expect(
        () => AiCookingResponse.fromJson({'estimated_total_minutes': 10}),
        throwsFormatException,
      );
    });
  });

  group('AiCookingService built-in engine', () {
    final service = AiCookingService();
    const settings = AppSettings();

    test('interprets boiling two bowls of rice with stages', () async {
      final resp = await service.interpretInstruction(
        instruction: "I'm boiling two bowls of rice",
        settings: settings,
      );
      expect(resp.dish, 'Rice');
      expect(resp.needsClarification, isFalse);
      expect(resp.stages.length, 3);
      expect(resp.estimatedTotalMinutes, greaterThanOrEqualTo(15));
      expect(resp.safetyWarnings, isNotEmpty);
    });

    test('asks clarification when dal method is omitted', () async {
      final resp = await service.interpretInstruction(
        instruction: 'I am making dal',
        settings: settings,
      );
      expect(resp.dish, 'Dal');
      expect(resp.needsClarification, isTrue);
      expect(resp.clarificationQuestions, isNotEmpty);
    });

    test('recognizes pressure cooker for dal without clarification', () async {
      final resp = await service.interpretInstruction(
        instruction: "I'm making dal in a pressure cooker",
        settings: settings,
      );
      expect(resp.dish, 'Dal');
      expect(resp.needsClarification, isFalse);
      expect(resp.method, contains('Pressure Cooker'));
      expect(resp.safetyWarnings, isNotEmpty);
    });

    test('keeps simple tea to a single stage', () async {
      final resp = await service.interpretInstruction(
        instruction: 'Making 2 cups of tea',
        settings: settings,
      );
      expect(resp.dish, 'Tea');
      expect(resp.stages.length, 1);
    });
  });

  group('CookingSession wall-clock timer & stages', () {
    test('computes remaining seconds and current stage accurately', () {
      final start = DateTime(2026, 1, 1, 12, 0, 0);
      final targetEnd = start.add(const Duration(minutes: 20));
      final session = CookingSession(
        id: 'test-1',
        dishName: 'Rice',
        originalPrompt: 'Boiling rice',
        quantity: '2 bowls',
        method: 'Boiling',
        stages: const [
          CookingStage(
            name: 'Boiling',
            durationSeconds: 12 * 60,
            notificationMessage: 'Boiling',
          ),
          CookingStage(
            name: 'Simmering',
            durationSeconds: 8 * 60,
            notificationMessage: 'Ready',
          ),
        ],
        totalDurationSeconds: 20 * 60,
        remainingSecondsAtPause: 20 * 60,
        targetEndTimeMs: targetEnd.millisecondsSinceEpoch,
        status: CookingSessionStatus.running,
        createdAtMs: start.millisecondsSinceEpoch,
        completionMessage: 'Your rice is ready!',
      );

      final at5Min = start.add(const Duration(minutes: 5));
      expect(session.computeRemainingSeconds(at5Min), 15 * 60);
      expect(session.computeCurrentStageIndex(at5Min), 0);

      final at14Min = start.add(const Duration(minutes: 14));
      expect(session.computeRemainingSeconds(at14Min), 6 * 60);
      expect(session.computeCurrentStageIndex(at14Min), 1);

      final at21Min = start.add(const Duration(minutes: 21));
      expect(session.computeRemainingSeconds(at21Min), 0);
    });
  });

  group('TimeFormatter', () {
    test('formats MM:SS and HH:MM:SS', () {
      expect(TimeFormatter.formatCountdown(75), '01:15');
      expect(TimeFormatter.formatCountdown(3665), '01:01:05');
    });
  });
}
