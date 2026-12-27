import 'package:flutter/material.dart';

import 'package:smart_kitchen_alarm/ui/core/app_theme.dart';
import '../view_models/home_view_model.dart';
import 'widgets/clarification_dialog.dart';
import 'widgets/session_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    super.key,
    required this.viewModel,
    required this.onOpenSessionDetail,
    required this.onOpenKitchenTab,
    this.prefilledPrompt,
  });

  final HomeViewModel viewModel;
  final void Function(String sessionId) onOpenSessionDetail;
  final VoidCallback onOpenKitchenTab;
  final String? prefilledPrompt;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _inputController = TextEditingController();
  bool _dialogOpen = false;

  static const _quickPrompts = [
    "I'm boiling two bowls of rice",
    'Making dal in a pressure cooker',
    'Cooking aloo sabji',
    'Making 2 cups of tea',
  ];

  @override
  void initState() {
    super.initState();
    widget.viewModel.addListener(_handleViewModelEvents);
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.prefilledPrompt != null &&
        widget.prefilledPrompt != oldWidget.prefilledPrompt) {
      _inputController.text = widget.prefilledPrompt!;
    }
  }

  @override
  void dispose() {
    widget.viewModel.removeListener(_handleViewModelEvents);
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _handleViewModelEvents() async {
    if (!mounted || _dialogOpen) return;

    final clarification = widget.viewModel.pendingClarification;
    if (clarification != null) {
      _dialogOpen = true;
      final answer = await showDialog<String>(
        context: context,
        builder: (_) => ClarificationDialog(response: clarification),
      );
      _dialogOpen = false;
      widget.viewModel.dismissClarification();
      if (answer != null && mounted) {
        await widget.viewModel.submitInstruction(
          widget.viewModel.pendingPrompt,
          clarificationAnswer: answer,
        );
      }
      return;
    }

    final confirmation = widget.viewModel.pendingConfirmation;
    if (confirmation != null) {
      _dialogOpen = true;
      final confirmedMinutes = await showModalBottomSheet<int>(
        context: context,
        isScrollControlled: true,
        backgroundColor: AppTheme.warmIvory,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        builder: (_) => PlanConfirmationSheet(response: confirmation),
      );
      _dialogOpen = false;
      if (confirmedMinutes != null && mounted) {
        await widget.viewModel.confirmAndStart(
          overrideMinutes: confirmedMinutes,
        );
        _inputController.clear();
      } else {
        widget.viewModel.dismissConfirmation();
      }
    }
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    widget.viewModel.submitInstruction(_inputController.text);
  }

  String _greetingText() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Good Morning';
    if (hour < 17) return 'Good Afternoon';
    return 'Good Evening';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final vm = widget.viewModel;
            final sessions = vm.activeSessions;

            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(
                                        Icons.wb_sunny_rounded,
                                        size: 18,
                                        color: AppTheme.caramelOrange,
                                      ),
                                      const SizedBox(width: 6),
                                      Text(
                                        _greetingText(),
                                        style: const TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w700,
                                          color: AppTheme.mutedBrown,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'What are you cooking today?',
                                    style: AppTheme.displayFont(
                                      fontSize: 28,
                                      fontWeight: FontWeight.w600,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            InkWell(
                              onTap: widget.onOpenKitchenTab,
                              borderRadius: BorderRadius.circular(999),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 7,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.cream,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 8,
                                      height: 8,
                                      decoration: BoxDecoration(
                                        color: sessions.isNotEmpty
                                            ? AppTheme.caramelOrange
                                            : AppTheme.outline,
                                        shape: BoxShape.circle,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      '${sessions.length} active',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.darkBrown,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 18),
                        if (vm.errorMessage != null)
                          _BannerCard(
                            message: vm.errorMessage!,
                            color: AppTheme.alertRed,
                            onDismiss: vm.clearError,
                          ),
                        if (vm.voiceBannerMessage != null)
                          _BannerCard(
                            message: vm.voiceBannerMessage!,
                            color: AppTheme.mutedOlive,
                            onDismiss: vm.clearVoiceBanner,
                          ),
                        Stack(
                          clipBehavior: Clip.none,
                          alignment: Alignment.bottomCenter,
                          children: [
                            Container(
                              margin: const EdgeInsets.only(bottom: 32),
                              padding:
                                  const EdgeInsets.fromLTRB(18, 16, 18, 42),
                              decoration: BoxDecoration(
                                color: AppTheme.cardSurface,
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: AppTheme.darkBrown
                                        .withValues(alpha: 0.06),
                                    blurRadius: 24,
                                    offset: const Offset(0, 6),
                                  ),
                                ],
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  TextField(
                                    controller: _inputController,
                                    minLines: 2,
                                    maxLines: 4,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _submit(),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: AppTheme.darkBrown,
                                      height: 1.4,
                                    ),
                                    decoration: const InputDecoration(
                                      hintText:
                                          "I'm boiling two bowls of rice and making dal.",
                                      hintStyle: TextStyle(
                                        color: AppTheme.mutedBrown,
                                      ),
                                      border: InputBorder.none,
                                      enabledBorder: InputBorder.none,
                                      focusedBorder: InputBorder.none,
                                      filled: false,
                                      contentPadding: EdgeInsets.zero,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        vm.isListening
                                            ? 'Listening... speak now'
                                            : 'Tap mic to speak or type',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: vm.isListening
                                              ? AppTheme.alertRed
                                              : AppTheme.mutedBrown,
                                        ),
                                      ),
                                      if (_inputController.text.isNotEmpty)
                                        GestureDetector(
                                          onTap: () {
                                            _inputController.clear();
                                            setState(() {});
                                          },
                                          child: const Icon(
                                            Icons.close_rounded,
                                            size: 18,
                                            color: AppTheme.mutedBrown,
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              bottom: 0,
                              child: GestureDetector(
                                onTap: () {
                                  vm.toggleVoiceListening(
                                    onTextUpdate: (text) {
                                      _inputController.text = text;
                                      _inputController.selection =
                                          TextSelection.fromPosition(
                                        TextPosition(offset: text.length),
                                      );
                                    },
                                  );
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: vm.isListening
                                        ? AppTheme.alertRed
                                        : AppTheme.caramelOrange,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: AppTheme.warmIvory,
                                      width: 6,
                                    ),
                                    boxShadow: [
                                      BoxShadow(
                                        color: AppTheme.caramelOrange
                                            .withValues(alpha: 0.35),
                                        blurRadius: 20,
                                        offset: const Offset(0, 6),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    vm.isListening
                                        ? Icons.stop_rounded
                                        : Icons.mic_rounded,
                                    color: Colors.white,
                                    size: 28,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: FilledButton.icon(
                            onPressed: vm.isInterpreting ? null : _submit,
                            icon: vm.isInterpreting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : const Icon(Icons.auto_awesome),
                            label: Text(
                              vm.isInterpreting
                                  ? 'Understanding dish...'
                                  : 'Start Cooking',
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: _quickPrompts.map((prompt) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ActionChip(
                                  backgroundColor: AppTheme.cream,
                                  side: BorderSide.none,
                                  shape: const StadiumBorder(),
                                  label: Text(
                                    prompt,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w600,
                                      color: AppTheme.darkBrown,
                                    ),
                                  ),
                                  onPressed: () {
                                    _inputController.text = prompt;
                                    setState(() {});
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Active Sessions',
                              style: AppTheme.displayFont(fontSize: 20),
                            ),
                            if (sessions.isNotEmpty)
                              TextButton(
                                onPressed: widget.onOpenKitchenTab,
                                child: const Text(
                                  'See all',
                                  style: TextStyle(
                                    color: AppTheme.caramelOrange,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                if (sessions.isEmpty)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.fromLTRB(20, 8, 20, 32),
                      child: Card(
                        color: AppTheme.cream,
                        child: Padding(
                          padding: EdgeInsets.all(24),
                          child: Column(
                            children: [
                              Icon(
                                Icons.soup_kitchen_outlined,
                                size: 42,
                                color: AppTheme.mutedBrown,
                              ),
                              SizedBox(height: 10),
                              Text(
                                'No active timers yet',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkBrown,
                                ),
                              ),
                              SizedBox(height: 4),
                              Text(
                                'Describe your dish above and put your phone aside.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 13,
                                  color: AppTheme.mutedBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList.builder(
                      itemCount: sessions.length,
                      itemBuilder: (context, index) {
                        final session = sessions[index];
                        return SessionCard(
                          session: session,
                          onTap: () => widget.onOpenSessionDetail(session.id),
                          onPause: () => vm.pauseSession(session.id),
                          onResume: () => vm.resumeSession(session.id),
                          onAcknowledge: () =>
                              vm.acknowledgeSession(session.id),
                          onSnooze: () => vm.snoozeSession(
                            session.id,
                            const Duration(minutes: 2),
                          ),
                          onCancel: () => vm.cancelSession(session.id),
                        );
                      },
                    ),
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BannerCard extends StatelessWidget {
  const _BannerCard({
    required this.message,
    required this.color,
    required this.onDismiss,
  });

  final String message;
  final Color color;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onDismiss,
            icon: Icon(Icons.close, size: 18, color: color),
          ),
        ],
      ),
    );
  }
}
