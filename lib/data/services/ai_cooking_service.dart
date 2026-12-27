import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../domain/models/app_settings.dart';
import '../../domain/models/cooking_stage.dart';
import '../models/ai_cooking_response.dart';

class AiCookingService {
  AiCookingService({http.Client? httpClient})
      : _httpClient = httpClient ?? http.Client();

  final http.Client _httpClient;

  static const String _systemPrompt = '''
You are an expert AI Kitchen Assistant. The user will describe what they are cooking in natural language (plus optional user stove/heat preferences and clarification answers).
Respond ONLY with valid JSON matching this exact schema:
{
  "dish": "Short dish name (e.g., Rice, Toor Dal, Aloo Sabji)",
  "quantity": "Parsed quantity or 'Standard serving'",
  "method": "Cooking method (e.g., Pressure Cooker, Boiling, Pan Frying)",
  "estimated_total_minutes": 20,
  "needs_clarification": false,
  "clarification_questions": [],
  "uncertainty_note": "Brief note about why time is an estimate (e.g. stove flame, pot thickness, soaked vs dry).",
  "safety_warnings": ["Relevant kitchen or food-safety reminder"],
  "requires_attention": true,
  "completion_message": "Your rice is ready!",
  "stages": [
    {
      "name": "Stage name",
      "duration_minutes": 12,
      "notification": "Contextual spoken alert for this stage",
      "requires_attention": false
    }
  ]
}

Rules:
1. Never claim a timer can physically detect doneness; always frame durations as estimates.
2. Keep stages practical and concise (1 stage for simple drinks like tea, 2-4 stages for rice/dal/sabji).
3. The sum of stage duration_minutes should equal estimated_total_minutes.
4. Only set needs_clarification=true and ask 1-2 short questions if a critical variable is missing (e.g., pressure cooker vs open pot for dal/beans, soft vs hard boiled for eggs) AND no clarification answers were already supplied.
5. For pressure cookers, hot oil, boiling milk, or meat, include a brief supervision/food-safety warning in safety_warnings.
''';

  Future<AiCookingResponse> interpretInstruction({
    required String instruction,
    required AppSettings settings,
    String? clarificationContext,
  }) async {
    final trimmed = instruction.trim();
    if (trimmed.isEmpty) {
      throw ArgumentError('Cooking instruction cannot be empty.');
    }

    final hasApiKey = settings.aiApiKey.trim().isNotEmpty;

    if (settings.aiProvider == AiProviderType.gemini && hasApiKey) {
      try {
        return await _callGeminiApi(
          instruction: trimmed,
          settings: settings,
          clarificationContext: clarificationContext,
        );
      } catch (_) {}
    } else if (settings.aiProvider == AiProviderType.openAiCompatible &&
        hasApiKey) {
      try {
        return await _callOpenAiApi(
          instruction: trimmed,
          settings: settings,
          clarificationContext: clarificationContext,
        );
      } catch (_) {}
    }

    return _builtInEngine(
      instruction: trimmed,
      settings: settings,
      clarificationContext: clarificationContext,
    );
  }

  Future<AiCookingResponse> _callGeminiApi({
    required String instruction,
    required AppSettings settings,
    String? clarificationContext,
  }) async {
    final model = settings.aiModel.trim().isEmpty
        ? 'gemini-2.5-flash'
        : settings.aiModel.trim();
    final uri = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/models/$model:generateContent?key=${settings.aiApiKey.trim()}',
    );

    final userMessage = _buildUserPrompt(
      instruction: instruction,
      settings: settings,
      clarificationContext: clarificationContext,
    );

    final response = await _httpClient
        .post(
          uri,
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'systemInstruction': {
              'parts': [
                {'text': _systemPrompt},
              ],
            },
            'contents': [
              {
                'role': 'user',
                'parts': [
                  {'text': userMessage},
                ],
              },
            ],
            'generationConfig': {
              'temperature': 0.2,
              'responseMimeType': 'application/json',
            },
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Gemini API error ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final candidates = decoded['candidates'] as List<dynamic>? ?? [];
    if (candidates.isEmpty) {
      throw const FormatException('Empty Gemini response');
    }
    final content =
        candidates.first['content']?['parts']?[0]?['text'] as String?;
    if (content == null || content.isEmpty) {
      throw const FormatException('Missing text in Gemini response');
    }
    return _parseJsonText(content);
  }

  Future<AiCookingResponse> _callOpenAiApi({
    required String instruction,
    required AppSettings settings,
    String? clarificationContext,
  }) async {
    final baseUrl = settings.aiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final uri = Uri.parse('$baseUrl/chat/completions');
    final model = settings.aiModel.trim().isEmpty
        ? 'gpt-4o-mini'
        : settings.aiModel.trim();

    final userMessage = _buildUserPrompt(
      instruction: instruction,
      settings: settings,
      clarificationContext: clarificationContext,
    );

    final response = await _httpClient
        .post(
          uri,
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${settings.aiApiKey.trim()}',
          },
          body: jsonEncode({
            'model': model,
            'temperature': 0.2,
            'response_format': {'type': 'json_object'},
            'messages': [
              {'role': 'system', 'content': _systemPrompt},
              {'role': 'user', 'content': userMessage},
            ],
          }),
        )
        .timeout(const Duration(seconds: 20));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('OpenAI API error ${response.statusCode}');
    }

    final decoded = jsonDecode(response.body) as Map<String, dynamic>;
    final choices = decoded['choices'] as List<dynamic>? ?? [];
    if (choices.isEmpty) {
      throw const FormatException('Empty OpenAI response');
    }
    final content = choices.first['message']?['content'] as String?;
    if (content == null || content.isEmpty) {
      throw const FormatException('Missing message content');
    }
    return _parseJsonText(content);
  }

  String _buildUserPrompt({
    required String instruction,
    required AppSettings settings,
    String? clarificationContext,
  }) {
    final buffer = StringBuffer()
      ..writeln('User instruction: "$instruction"')
      ..writeln('Default stove: ${settings.defaultStoveType.label}')
      ..writeln('Default heat: ${settings.defaultHeatLevel.label}');
    if (clarificationContext != null &&
        clarificationContext.trim().isNotEmpty) {
      buffer.writeln(
        'User clarification answers (do not ask further clarifications): $clarificationContext',
      );
    }
    return buffer.toString();
  }

  AiCookingResponse _parseJsonText(String raw) {
    var cleaned = raw.trim();
    if (cleaned.startsWith('```')) {
      cleaned = cleaned
          .replaceFirst(RegExp(r'^```(?:json)?\s*'), '')
          .replaceFirst(RegExp(r'\s*```$'), '')
          .trim();
    }
    final jsonMap = jsonDecode(cleaned) as Map<String, dynamic>;
    return AiCookingResponse.fromJson(jsonMap);
  }

  AiCookingResponse _builtInEngine({
    required String instruction,
    required AppSettings settings,
    String? clarificationContext,
  }) {
    final combined =
        clarificationContext != null && clarificationContext.trim().isNotEmpty
            ? '$instruction. $clarificationContext'
            : instruction;
    final lower = combined.toLowerCase();
    final hasClarification =
        clarificationContext != null && clarificationContext.trim().isNotEmpty;

    final quantity = _extractQuantity(lower);
    final qtyMultiplier = _quantityMultiplier(lower);
    final heatFactor = _heatFactor(lower, settings);
    final stoveNote = lower.contains('induction')
        ? 'Induction'
        : (lower.contains('gas') ? 'Gas' : settings.defaultStoveType.label);

    final isPressureCooker = lower.contains('pressure cooker') ||
        lower.contains('cooker') ||
        lower.contains('whistle');
    final isSoaked = lower.contains('soaked') || lower.contains('soak');

    if (_containsAny(lower, ['rice', 'chawal', 'biryani', 'pulao'])) {
      if (isPressureCooker) {
        final totalMin =
            _scaleMinutes(12, qtyMultiplier, heatFactor, min: 8, max: 25);
        final buildMin = (totalMin * 0.5).round().clamp(3, totalMin - 2);
        final whistleMin = (totalMin - buildMin).clamp(2, totalMin);
        return AiCookingResponse(
          dish: 'Rice',
          quantity: quantity,
          method: 'Pressure Cooker ($stoveNote)',
          estimatedTotalMinutes: buildMin + whistleMin,
          stages: [
            CookingStage(
              name: 'Pressure Building',
              durationSeconds: buildMin * 60,
              notificationMessage:
                  'Your rice cooker should be reaching pressure.',
            ),
            CookingStage(
              name: 'Whistles & Final Cook',
              durationSeconds: whistleMin * 60,
              notificationMessage:
                  'Turn off heat and let pressure release naturally.',
              requiresAttention: true,
            ),
          ],
          completionMessage:
              'Your rice is ready! Let pressure settle before opening.',
          requiresAttention: true,
          safetyWarnings: const [
            'Supervise the pressure cooker and never force-open the lid while pressurized.',
            'Do not leave an active stove unattended.',
          ],
          uncertaintyNote:
              'Estimated for $stoveNote; rice variety and soaking affect cooking time.',
        );
      }

      final totalMin = _scaleMinutes(
        isSoaked ? 15 : 20,
        qtyMultiplier,
        heatFactor,
        min: 10,
        max: 35,
      );
      final boilWaterMin = (totalMin * 0.25).round().clamp(2, 6);
      final boilRiceMin = (totalMin * 0.45).round().clamp(4, 15);
      final simmerMin = (totalMin - boilWaterMin - boilRiceMin).clamp(3, 12);
      final sumMin = boilWaterMin + boilRiceMin + simmerMin;

      return AiCookingResponse(
        dish: 'Rice',
        quantity: quantity,
        method: 'Boiling & Simmering ($stoveNote)',
        estimatedTotalMinutes: sumMin,
        stages: [
          CookingStage(
            name: 'Water Heating',
            durationSeconds: boilWaterMin * 60,
            notificationMessage:
                'Water should be hot now - check your rice pot.',
          ),
          CookingStage(
            name: 'Rice Boiling',
            durationSeconds: boilRiceMin * 60,
            notificationMessage: 'Your rice is boiling. Lower heat to simmer.',
            requiresAttention: true,
          ),
          CookingStage(
            name: 'Simmering',
            durationSeconds: simmerMin * 60,
            notificationMessage: 'Your rice is ready!',
            requiresAttention: true,
          ),
        ],
        completionMessage: 'Your rice is ready!',
        requiresAttention: true,
        safetyWarnings: const [
          'Check water level to prevent scorching at the bottom.',
          'Do not leave an active stove unattended.',
        ],
        uncertaintyNote:
            'Estimated for $stoveNote; check grain softness before turning off heat.',
      );
    }

    if (_containsAny(lower, ['dal', 'daal', 'lentil', 'rajma', 'chana'])) {
      if (!hasClarification &&
          !isPressureCooker &&
          !_containsAny(lower, ['pot', 'pan', 'open', 'boil'])) {
        return const AiCookingResponse(
          dish: 'Dal',
          quantity: 'Standard serving',
          method: 'Needs clarification',
          estimatedTotalMinutes: 18,
          stages: [
            CookingStage(
              name: 'Cooking Dal',
              durationSeconds: 18 * 60,
              notificationMessage: 'Your dal needs attention.',
              requiresAttention: true,
            ),
          ],
          completionMessage: 'Your dal is ready!',
          requiresAttention: true,
          needsClarification: true,
          clarificationQuestions: [
            'Are you using a pressure cooker or an open pot?',
            'Is the dal pre-soaked or dry?',
          ],
        );
      }

      if (isPressureCooker) {
        final base = isSoaked ? 12 : 18;
        final totalMin =
            _scaleMinutes(base, qtyMultiplier, heatFactor, min: 10, max: 35);
        final buildMin = (totalMin * 0.4).round().clamp(3, 10);
        final cookMin = (totalMin - buildMin).clamp(5, 25);
        return AiCookingResponse(
          dish: 'Dal',
          quantity: quantity,
          method: 'Pressure Cooker ($stoveNote)',
          estimatedTotalMinutes: buildMin + cookMin,
          stages: [
            CookingStage(
              name: 'Heating & Pressure Build',
              durationSeconds: buildMin * 60,
              notificationMessage: 'Pressure is building for your dal.',
            ),
            CookingStage(
              name: 'Pressure Cooking (3–4 whistles)',
              durationSeconds: cookMin * 60,
              notificationMessage:
                  'Your dal needs attention - turn off heat after whistles.',
              requiresAttention: true,
            ),
          ],
          completionMessage:
              'Your dal is ready! Allow natural pressure release.',
          requiresAttention: true,
          safetyWarnings: const [
            'Count whistles carefully and supervise the pressure cooker.',
            'Wait for steam to release completely before opening the lid.',
          ],
          uncertaintyNote:
              'Whistle timing varies with stove flame and dal quantity.',
        );
      }

      final totalMin = _scaleMinutes(
        isSoaked ? 25 : 38,
        qtyMultiplier,
        heatFactor,
        min: 18,
        max: 60,
      );
      final boilMin = (totalMin * 0.35).round().clamp(5, 15);
      final simmerMin = (totalMin - boilMin).clamp(10, 45);
      return AiCookingResponse(
        dish: 'Dal',
        quantity: quantity,
        method: 'Open Pot Simmering ($stoveNote)',
        estimatedTotalMinutes: boilMin + simmerMin,
        stages: [
          CookingStage(
            name: 'Boiling',
            durationSeconds: boilMin * 60,
            notificationMessage:
                'Your dal is boiling. Skim foam and reduce to a simmer.',
            requiresAttention: true,
          ),
          CookingStage(
            name: 'Simmering',
            durationSeconds: simmerMin * 60,
            notificationMessage: 'Your dal is ready!',
            requiresAttention: true,
          ),
        ],
        completionMessage: 'Your dal is ready!',
        requiresAttention: true,
        safetyWarnings: const [
          'Stir occasionally so dal does not stick to the bottom.',
        ],
        uncertaintyNote:
            'Open-pot dal time varies by lentil type and soaking time.',
      );
    }

    if (_containsAny(lower, [
      'sabji',
      'sabzi',
      'aloo',
      'bhindi',
      'gobi',
      'vegetable',
      'veggie',
      'stir fry'
    ])) {
      final dishName = lower.contains('aloo')
          ? 'Aloo Sabji'
          : (lower.contains('bhindi')
              ? 'Bhindi Sabji'
              : (lower.contains('gobi') ? 'Gobi Sabji' : 'Vegetable Sabji'));
      final totalMin =
          _scaleMinutes(18, qtyMultiplier, heatFactor, min: 10, max: 35);
      const oilMin = 2;
      const spiceMin = 2;
      final vegMin = (totalMin - oilMin - spiceMin - 3).clamp(4, 22);
      const finalMin = 3;
      final sumMin = oilMin + spiceMin + vegMin + finalMin;

      return AiCookingResponse(
        dish: dishName,
        quantity: quantity,
        method: 'Pan Cooking ($stoveNote)',
        estimatedTotalMinutes: sumMin,
        stages: [
          const CookingStage(
            name: 'Oil Heating',
            durationSeconds: oilMin * 60,
            notificationMessage: 'Oil should be hot - add whole spices.',
            requiresAttention: true,
          ),
          const CookingStage(
            name: 'Spices & Aromatics',
            durationSeconds: spiceMin * 60,
            notificationMessage: 'Spices are ready - add your vegetables.',
            requiresAttention: true,
          ),
          CookingStage(
            name: 'Vegetables Cooking',
            durationSeconds: vegMin * 60,
            notificationMessage:
                'Your vegetables are almost cooked. Give them a stir!',
            requiresAttention: true,
          ),
          CookingStage(
            name: 'Final Cooking',
            durationSeconds: finalMin * 60,
            notificationMessage: 'Your $dishName is ready!',
            requiresAttention: true,
          ),
        ],
        completionMessage: 'Your $dishName is ready!',
        requiresAttention: true,
        safetyWarnings: const [
          'Stir periodically to avoid burning spices or vegetables.',
          'Keep active stove supervised.',
        ],
        uncertaintyNote:
            'Vegetable cut size and moisture content affect cooking speed.',
      );
    }

    if (_containsAny(lower, ['tea', 'chai', 'coffee'])) {
      final isCoffee = lower.contains('coffee');
      final dishName = isCoffee ? 'Coffee' : 'Tea';
      final totalMin =
          _scaleMinutes(5, qtyMultiplier, heatFactor, min: 3, max: 10);
      return AiCookingResponse(
        dish: dishName,
        quantity: quantity,
        method: 'Boiling ($stoveNote)',
        estimatedTotalMinutes: totalMin,
        stages: [
          CookingStage(
            name: 'Brewing & Boiling',
            durationSeconds: totalMin * 60,
            notificationMessage: 'Your ${dishName.toLowerCase()} is ready!',
            requiresAttention: true,
          ),
        ],
        completionMessage: 'Your ${dishName.toLowerCase()} is ready!',
        requiresAttention: true,
        safetyWarnings: const [
          'Watch closely near the end so milk does not boil over.',
        ],
        uncertaintyNote: 'Estimated for $stoveNote; watch for rolling boil.',
      );
    }

    if (lower.contains('milk')) {
      final totalMin =
          _scaleMinutes(6, qtyMultiplier, heatFactor, min: 3, max: 12);
      return AiCookingResponse(
        dish: 'Milk',
        quantity: quantity,
        method: 'Boiling ($stoveNote)',
        estimatedTotalMinutes: totalMin,
        stages: [
          CookingStage(
            name: 'Heating Milk',
            durationSeconds: totalMin * 60,
            notificationMessage: 'Watch your milk - it should be boiling soon!',
            requiresAttention: true,
          ),
        ],
        completionMessage: 'Your milk is ready!',
        requiresAttention: true,
        safetyWarnings: const [
          'Stay near the stove - milk boils over rapidly once it foams.',
        ],
        uncertaintyNote: 'Time depends on starting milk temperature and pot.',
      );
    }

    if (_containsAny(lower, ['egg', 'eggs'])) {
      final isOmelette =
          lower.contains('omelette') || lower.contains('scramble');
      if (isOmelette) {
        return AiCookingResponse(
          dish: 'Omelette',
          quantity: quantity,
          method: 'Pan Frying ($stoveNote)',
          estimatedTotalMinutes: 5,
          stages: const [
            CookingStage(
              name: 'Pan Heating',
              durationSeconds: 90,
              notificationMessage: 'Pan is hot - pour in your eggs.',
              requiresAttention: true,
            ),
            CookingStage(
              name: 'Cooking Omelette',
              durationSeconds: 210,
              notificationMessage: 'Your omelette is ready!',
              requiresAttention: true,
            ),
          ],
          completionMessage: 'Your omelette is ready!',
          requiresAttention: true,
          safetyWarnings: const [
            'Cook eggs until whites and yolks are firm for food safety.',
          ],
          uncertaintyNote: 'Pan thickness and heat level affect browning.',
        );
      }

      if (!hasClarification &&
          !_containsAny(lower, ['soft', 'medium', 'hard'])) {
        return const AiCookingResponse(
          dish: 'Boiled Eggs',
          quantity: 'Standard serving',
          method: 'Boiling',
          estimatedTotalMinutes: 10,
          stages: [
            CookingStage(
              name: 'Boiling Eggs',
              durationSeconds: 600,
              notificationMessage: 'Your eggs are ready!',
            ),
          ],
          completionMessage: 'Your eggs are ready!',
          requiresAttention: true,
          needsClarification: true,
          clarificationQuestions: [
            'Do you want soft, medium, or hard-boiled eggs?',
          ],
        );
      }

      final boilMin =
          lower.contains('soft') ? 6 : (lower.contains('medium') ? 8 : 11);
      return AiCookingResponse(
        dish: 'Boiled Eggs',
        quantity: quantity,
        method: 'Boiling ($stoveNote)',
        estimatedTotalMinutes: boilMin + 3,
        stages: [
          const CookingStage(
            name: 'Water Heating',
            durationSeconds: 3 * 60,
            notificationMessage: 'Water should be boiling - gently lower eggs.',
            requiresAttention: true,
          ),
          CookingStage(
            name: 'Boiling Eggs',
            durationSeconds: boilMin * 60,
            notificationMessage:
                'Your boiled eggs are ready! Transfer to cold water.',
            requiresAttention: true,
          ),
        ],
        completionMessage: 'Your boiled eggs are ready!',
        requiresAttention: true,
        safetyWarnings: const [
          'Use a spoon to lower eggs gently into hot water.',
        ],
        uncertaintyNote: 'Refrigerated eggs may need 1 extra minute.',
      );
    }

    if (_containsAny(lower,
        ['pasta', 'spaghetti', 'penne', 'macaroni', 'noodle', 'maggi'])) {
      final isMaggi = lower.contains('maggi') || lower.contains('instant');
      final dishName = isMaggi ? 'Instant Noodles' : 'Pasta';
      final totalMin = isMaggi
          ? 4
          : _scaleMinutes(14, qtyMultiplier, heatFactor, min: 10, max: 22);
      if (isMaggi) {
        return AiCookingResponse(
          dish: dishName,
          quantity: quantity,
          method: 'Boiling ($stoveNote)',
          estimatedTotalMinutes: totalMin,
          stages: const [
            CookingStage(
              name: 'Boiling Noodles',
              durationSeconds: 4 * 60,
              notificationMessage: 'Your noodles are ready!',
              requiresAttention: true,
            ),
          ],
          completionMessage: 'Your noodles are ready!',
          requiresAttention: true,
          uncertaintyNote: 'Check noodle softness and broth consistency.',
        );
      }

      const waterMin = 4;
      final cookMin = (totalMin - waterMin).clamp(6, 18);
      return AiCookingResponse(
        dish: dishName,
        quantity: quantity,
        method: 'Boiling ($stoveNote)',
        estimatedTotalMinutes: waterMin + cookMin,
        stages: [
          const CookingStage(
            name: 'Water Boiling',
            durationSeconds: waterMin * 60,
            notificationMessage: 'Water is boiling - add pasta and salt.',
            requiresAttention: true,
          ),
          CookingStage(
            name: 'Pasta Cooking',
            durationSeconds: cookMin * 60,
            notificationMessage: 'Your pasta is ready! Check for al dente.',
            requiresAttention: true,
          ),
        ],
        completionMessage: 'Your pasta is ready!',
        requiresAttention: true,
        safetyWarnings: const [
          'Drain hot pasta water carefully into a colander.',
        ],
        uncertaintyNote: 'Pasta shapes vary; taste-test 1 minute before end.',
      );
    }

    if (_containsAny(lower, ['chicken', 'mutton', 'lamb', 'fish', 'meat'])) {
      final dishName = lower.contains('chicken')
          ? 'Chicken'
          : (lower.contains('fish') ? 'Fish' : 'Meat Dish');
      final base = lower.contains('fish') ? 12 : (isPressureCooker ? 20 : 30);
      final totalMin =
          _scaleMinutes(base, qtyMultiplier, heatFactor, min: 10, max: 50);
      final prepMin = (totalMin * 0.3).round().clamp(3, 12);
      final cookMin = (totalMin - prepMin).clamp(6, 40);
      return AiCookingResponse(
        dish: dishName,
        quantity: quantity,
        method: isPressureCooker
            ? 'Pressure Cooker ($stoveNote)'
            : 'Simmering / Pan ($stoveNote)',
        estimatedTotalMinutes: prepMin + cookMin,
        stages: [
          CookingStage(
            name: 'Searing & Base',
            durationSeconds: prepMin * 60,
            notificationMessage:
                '$dishName base is ready - cover to cook through.',
            requiresAttention: true,
          ),
          CookingStage(
            name: 'Cooking Through',
            durationSeconds: cookMin * 60,
            notificationMessage:
                'Your $dishName is ready! Verify internal doneness.',
            requiresAttention: true,
          ),
        ],
        completionMessage:
            'Your $dishName is ready! Verify it is fully cooked.',
        requiresAttention: true,
        safetyWarnings: const [
          'Food safety: Ensure poultry/meat is thoroughly cooked with no pink center (74°C / 165°F internal temp).',
          'Do not leave an active stove unattended.',
        ],
        uncertaintyNote:
            'Piece size and bone-in cuts strongly affect cooking duration.',
      );
    }

    final guessedDish = _guessDishName(instruction);
    final baseMinutes = _containsAny(lower, ['roast', 'bake', 'oven'])
        ? 25
        : (_containsAny(lower, ['fry', 'toast', 'grill']) ? 10 : 15);
    final totalMin = _scaleMinutes(
      baseMinutes,
      qtyMultiplier,
      heatFactor,
      min: 3,
      max: 60,
    );
    final midMin = (totalMin * 0.6).round().clamp(2, totalMin);
    final endMin = (totalMin - midMin).clamp(1, totalMin);

    final stages = totalMin <= 6
        ? [
            CookingStage(
              name: 'Cooking $guessedDish',
              durationSeconds: totalMin * 60,
              notificationMessage: 'Your $guessedDish is ready!',
              requiresAttention: true,
            ),
          ]
        : [
            CookingStage(
              name: 'Active Cooking',
              durationSeconds: midMin * 60,
              notificationMessage:
                  'Check your $guessedDish and stir if needed.',
              requiresAttention: true,
            ),
            CookingStage(
              name: 'Final Stage',
              durationSeconds: endMin * 60,
              notificationMessage: 'Your $guessedDish is ready!',
              requiresAttention: true,
            ),
          ];

    return AiCookingResponse(
      dish: guessedDish,
      quantity: quantity,
      method: isPressureCooker ? 'Pressure Cooker ($stoveNote)' : stoveNote,
      estimatedTotalMinutes: stages.fold(0, (s, e) => s + e.durationMinutes),
      stages: stages,
      completionMessage: 'Your $guessedDish is ready!',
      requiresAttention: true,
      safetyWarnings: const [
        'Check food visually and taste-test before serving.',
        'Keep active cooking supervised.',
      ],
      uncertaintyNote:
          'Estimated for $stoveNote (${settings.defaultHeatLevel.label} heat). Adjust time manually if needed.',
    );
  }

  bool _containsAny(String text, List<String> keywords) {
    return keywords.any((k) => text.contains(k));
  }

  String _extractQuantity(String lower) {
    final match = RegExp(
      r'\b(\d+(?:\.\d+)?|one|two|three|four|five|half)\s*(bowls?|cups?|plates?|servings?|eggs?|liters?|litres?|ml|grams?|g|kg|packets?)\b',
    ).firstMatch(lower);
    if (match != null) {
      return match.group(0)!;
    }
    return 'Standard serving';
  }

  double _quantityMultiplier(String lower) {
    if (_containsAny(lower, ['4 ', 'four ', '5 ', 'five ', '1 kg', '1kg'])) {
      return 1.35;
    }
    if (_containsAny(lower, ['3 ', 'three ', '500g', 'half kg'])) {
      return 1.2;
    }
    if (_containsAny(lower, ['2 ', 'two '])) {
      return 1.1;
    }
    return 1.0;
  }

  double _heatFactor(String lower, AppSettings settings) {
    if (lower.contains('low heat') || lower.contains('simmer')) return 1.2;
    if (lower.contains('high heat') || lower.contains('high flame')) {
      return 0.85;
    }
    if (lower.contains('medium heat')) return 1.0;
    return switch (settings.defaultHeatLevel) {
      HeatLevel.low => 1.15,
      HeatLevel.medium => 1.0,
      HeatLevel.high => 0.9,
    };
  }

  int _scaleMinutes(
    int base,
    double qtyMultiplier,
    double heatFactor, {
    required int min,
    required int max,
  }) {
    return (base * qtyMultiplier * heatFactor).round().clamp(min, max);
  }

  String _guessDishName(String raw) {
    var cleaned = raw
        .replaceAll(
          RegExp(
            r"\b(i'm|im|i am|making|cooking|boiling|frying|preparing|heating|steaming|some|a|an|the|two|three|four|bowls?|cups?|of|in|on|with)\b",
            caseSensitive: false,
          ),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.isEmpty) return 'Dish';
    final words = cleaned.split(' ').take(3).map((w) {
      if (w.isEmpty) return w;
      return w[0].toUpperCase() + w.substring(1);
    }).toList();
    return words.join(' ');
  }
}
