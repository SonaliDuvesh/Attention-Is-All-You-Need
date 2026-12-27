import 'package:flutter/material.dart';

import '../../../core/app_theme.dart';
import '../../home/view_models/home_view_model.dart';
import '../../home/views/widgets/session_card.dart';

class MyKitchenScreen extends StatelessWidget {
  const MyKitchenScreen({
    super.key,
    required this.viewModel,
    required this.onOpenSessionDetail,
    required this.onAddDish,
  });

  final HomeViewModel viewModel;
  final void Function(String sessionId) onOpenSessionDetail;
  final VoidCallback onAddDish;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: viewModel,
          builder: (context, _) {
            final sessions = viewModel.activeSessions;
            return CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 14),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'My Kitchen',
                                style: AppTheme.displayFont(fontSize: 28),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                sessions.isEmpty
                                    ? 'Nothing on the stove right now'
                                    : '${sessions.length} active cooking ${sessions.length == 1 ? 'session' : 'sessions'}',
                                style: const TextStyle(
                                  fontSize: 14,
                                  color: AppTheme.mutedBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton.filledTonal(
                          tooltip: 'Hands-free voice command',
                          style: IconButton.styleFrom(
                            backgroundColor: viewModel.isListening
                                ? AppTheme.alertRed
                                : AppTheme.cream,
                            foregroundColor: viewModel.isListening
                                ? Colors.white
                                : AppTheme.darkBrown,
                          ),
                          onPressed: () {
                            viewModel.toggleVoiceListening(
                              commandMode: true,
                              onTextUpdate: (_) {},
                            );
                          },
                          icon: Icon(
                            viewModel.isListening
                                ? Icons.hearing
                                : Icons.record_voice_over_outlined,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (sessions.isEmpty)
                  SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(32),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 72,
                              height: 72,
                              decoration: const BoxDecoration(
                                color: AppTheme.cream,
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.soup_kitchen_outlined,
                                size: 36,
                                color: AppTheme.mutedBrown,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Your kitchen is quiet',
                              style: AppTheme.displayFont(fontSize: 20),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Start a dish from Home and track every stage here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 14,
                                color: AppTheme.mutedBrown,
                              ),
                            ),
                            const SizedBox(height: 18),
                            FilledButton.icon(
                              onPressed: onAddDish,
                              icon: const Icon(Icons.add),
                              label: const Text('Cook Something'),
                            ),
                          ],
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
                          onTap: () => onOpenSessionDetail(session.id),
                          onPause: () => viewModel.pauseSession(session.id),
                          onResume: () => viewModel.resumeSession(session.id),
                          onAcknowledge: () =>
                              viewModel.acknowledgeSession(session.id),
                          onSnooze: () => viewModel.snoozeSession(
                            session.id,
                            const Duration(minutes: 2),
                          ),
                          onCancel: () => viewModel.cancelSession(session.id),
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
