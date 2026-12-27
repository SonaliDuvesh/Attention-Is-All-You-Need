import 'package:flutter/material.dart';

import 'data/repositories/cooking_repository.dart';
import 'data/repositories/settings_repository.dart';
import 'data/services/ai_cooking_service.dart';
import 'data/services/database_service.dart';
import 'data/services/notification_service.dart';
import 'data/services/tts_service.dart';
import 'data/services/voice_service.dart';
import 'ui/core/app_theme.dart';
import 'ui/features/shell/main_shell.dart';
import 'ui/features/welcome/views/welcome_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settingsRepo = SettingsRepository();
  await settingsRepo.load();

  final dbService = DatabaseService();
  final notificationService = NotificationService();
  final ttsService = TtsService();
  final voiceService = VoiceService();
  final aiService = AiCookingService();

  final cookingRepo = CookingRepository(
    databaseService: dbService,
    notificationService: notificationService,
    ttsService: ttsService,
    settingsRepository: settingsRepo,
  );
  await cookingRepo.init();

  runApp(
    AttentionApp(
      settingsRepository: settingsRepo,
      cookingRepository: cookingRepo,
      aiService: aiService,
      voiceService: voiceService,
    ),
  );
}

class AttentionApp extends StatefulWidget {
  const AttentionApp({
    super.key,
    required this.settingsRepository,
    required this.cookingRepository,
    required this.aiService,
    required this.voiceService,
  });

  final SettingsRepository settingsRepository;
  final CookingRepository cookingRepository;
  final AiCookingService aiService;
  final VoiceService voiceService;

  @override
  State<AttentionApp> createState() => _AttentionAppState();
}

class _AttentionAppState extends State<AttentionApp> {
  late bool _showWelcome;

  @override
  void initState() {
    super.initState();

    _showWelcome = widget.cookingRepository.activeSessions.isEmpty;
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Attention - Is All You Need',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme(),
      home: _showWelcome
          ? WelcomeScreen(
              onGetStarted: () => setState(() => _showWelcome = false),
            )
          : MainShell(
              settingsRepository: widget.settingsRepository,
              cookingRepository: widget.cookingRepository,
              aiService: widget.aiService,
              voiceService: widget.voiceService,
            ),
    );
  }
}
