import 'package:flutter/material.dart';

import 'package:smart_kitchen_alarm/data/repositories/cooking_repository.dart';
import 'package:smart_kitchen_alarm/data/repositories/settings_repository.dart';
import 'package:smart_kitchen_alarm/data/services/ai_cooking_service.dart';
import 'package:smart_kitchen_alarm/data/services/voice_service.dart';
import 'package:smart_kitchen_alarm/ui/core/app_theme.dart';
import 'package:smart_kitchen_alarm/ui/features/history/view_models/history_view_model.dart';
import 'package:smart_kitchen_alarm/ui/features/history/views/history_screen.dart';
import 'package:smart_kitchen_alarm/ui/features/home/view_models/home_view_model.dart';
import 'package:smart_kitchen_alarm/ui/features/home/views/home_screen.dart';
import 'package:smart_kitchen_alarm/ui/features/kitchen/views/my_kitchen_screen.dart';
import 'package:smart_kitchen_alarm/ui/features/session_detail/view_models/session_detail_view_model.dart';
import 'package:smart_kitchen_alarm/ui/features/session_detail/views/session_detail_screen.dart';
import 'package:smart_kitchen_alarm/ui/features/settings/view_models/settings_view_model.dart';
import 'package:smart_kitchen_alarm/ui/features/settings/views/settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({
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
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;
  String? _reusedPrompt;

  late final HomeViewModel _homeViewModel;
  late final HistoryViewModel _historyViewModel;
  late final SettingsViewModel _settingsViewModel;

  @override
  void initState() {
    super.initState();
    _homeViewModel = HomeViewModel(
      cookingRepository: widget.cookingRepository,
      aiService: widget.aiService,
      settingsRepository: widget.settingsRepository,
      voiceService: widget.voiceService,
    );
    _historyViewModel = HistoryViewModel(
      cookingRepository: widget.cookingRepository,
    );
    _settingsViewModel = SettingsViewModel(
      settingsRepository: widget.settingsRepository,
    );
  }

  @override
  void dispose() {
    _homeViewModel.dispose();
    _historyViewModel.dispose();
    _settingsViewModel.dispose();
    super.dispose();
  }

  void _openSessionDetail(String sessionId) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SessionDetailScreen(
          viewModel: SessionDetailViewModel(
            sessionId: sessionId,
            cookingRepository: widget.cookingRepository,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeScreen(
            viewModel: _homeViewModel,
            prefilledPrompt: _reusedPrompt,
            onOpenSessionDetail: _openSessionDetail,
            onOpenKitchenTab: () => setState(() => _selectedIndex = 1),
          ),
          MyKitchenScreen(
            viewModel: _homeViewModel,
            onOpenSessionDetail: _openSessionDetail,
            onAddDish: () => setState(() => _selectedIndex = 0),
          ),
          HistoryScreen(
            viewModel: _historyViewModel,
            onReusePrompt: (prompt) {
              setState(() {
                _reusedPrompt = prompt;
                _selectedIndex = 0;
              });
            },
          ),
          SettingsScreen(viewModel: _settingsViewModel),
        ],
      ),
      bottomNavigationBar: ListenableBuilder(
        listenable: widget.cookingRepository,
        builder: (context, _) {
          final activeCount = widget.cookingRepository.activeSessions.length;
          return Container(
            decoration: const BoxDecoration(
              border: Border(
                top: BorderSide(color: AppTheme.softBeige, width: 1),
              ),
            ),
            child: NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (idx) {
                setState(() => _selectedIndex = idx);
                if (idx == 2) {
                  _historyViewModel.load();
                }
              },
              destinations: [
                const NavigationDestination(
                  icon: Icon(Icons.home_outlined),
                  selectedIcon: Icon(Icons.home_rounded),
                  label: 'Home',
                ),
                NavigationDestination(
                  icon: Badge(
                    isLabelVisible: activeCount > 0,
                    backgroundColor: AppTheme.caramelOrange,
                    label: Text('$activeCount'),
                    child: const Icon(Icons.soup_kitchen_outlined),
                  ),
                  selectedIcon: Badge(
                    isLabelVisible: activeCount > 0,
                    backgroundColor: AppTheme.caramelOrange,
                    label: Text('$activeCount'),
                    child: const Icon(Icons.soup_kitchen_rounded),
                  ),
                  label: 'Kitchen',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.history_outlined),
                  selectedIcon: Icon(Icons.history_rounded),
                  label: 'History',
                ),
                const NavigationDestination(
                  icon: Icon(Icons.settings_outlined),
                  selectedIcon: Icon(Icons.settings_rounded),
                  label: 'Settings',
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
