import 'package:flutter/material.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_session.dart';
import 'package:smart_kitchen_alarm/ui/core/app_theme.dart';
import 'package:smart_kitchen_alarm/ui/core/time_formatter.dart';
import '../view_models/session_detail_view_model.dart';

class SessionDetailScreen extends StatelessWidget {
  const SessionDetailScreen({
    super.key,
    required this.viewModel,
  });

  final SessionDetailViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: const Icon(Icons.arrow_back_ios_new, size: 20),
        ),
        title: const Text('Cooking Now'),
        centerTitle: true,
      ),
      body: ListenableBuilder(
        listenable: viewModel,
        builder: (context, _) {
          final session = viewModel.session;
          if (session == null) {
            return const Center(
              child: Text('This cooking session has ended.'),
            );
          }

          final now = DateTime.now();
          final remaining = session.computeRemainingSeconds(now);
          final currentIdx = session.computeCurrentStageIndex(now);
          final progress = session.computeProgress(now);
          final isPaused = session.status == CookingSessionStatus.paused;
          final isAwaitingAck =
              session.status == CookingSessionStatus.awaitingAck;

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(22),
                  child: Column(
                    children: [
                      Text(
                        session.dishName,
                        style: AppTheme.displayFont(fontSize: 26),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${session.quantity} • ${session.method}',
                        style: const TextStyle(
                          fontSize: 14,
                          color: AppTheme.mutedBrown,
                        ),
                      ),
                      const SizedBox(height: 24),
                      SizedBox(
                        width: 210,
                        height: 210,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            SizedBox(
                              width: 210,
                              height: 210,
                              child: CircularProgressIndicator(
                                value: isAwaitingAck ? 1.0 : progress,
                                strokeWidth: 10,
                                backgroundColor: AppTheme.cream,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  isAwaitingAck
                                      ? AppTheme.alertRed
                                      : (isPaused
                                          ? AppTheme.caramelOrange
                                          : AppTheme.mutedOlive),
                                ),
                              ),
                            ),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  isAwaitingAck
                                      ? '00:00'
                                      : TimeFormatter.formatCountdown(
                                          remaining),
                                  style: AppTheme.timerFont(
                                    fontSize: 38,
                                    color: isAwaitingAck
                                        ? AppTheme.alertRed
                                        : AppTheme.darkBrown,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  isAwaitingAck
                                      ? 'Ready!'
                                      : (isPaused
                                          ? 'Paused'
                                          : 'Est. ${TimeFormatter.formatMinutesLabel(session.totalDurationSeconds)}'),
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                    color: isAwaitingAck
                                        ? AppTheme.alertRed
                                        : AppTheme.mutedBrown,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (isAwaitingAck) ...[
                        const SizedBox(height: 14),
                        Text(
                          session.completionMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.alertRed,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      if (!isAwaitingAck)
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            OutlinedButton(
                              onPressed: () => viewModel.adjustMinutes(-1),
                              child: const Text('-1m'),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () => viewModel.adjustMinutes(1),
                              child: const Text('+1m'),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton(
                              onPressed: () => viewModel.adjustMinutes(5),
                              child: const Text('+5m'),
                            ),
                          ],
                        ),
                      const SizedBox(height: 18),
                      if (isAwaitingAck)
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.alertRed,
                                ),
                                onPressed: () async {
                                  await viewModel.acknowledge();
                                  if (context.mounted) {
                                    Navigator.of(context).pop();
                                  }
                                },
                                icon: const Icon(Icons.check_circle_outline),
                                label: const Text('Stop Alarm'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: viewModel.snooze2Min,
                              icon: const Icon(Icons.snooze),
                              label: const Text('+2 min'),
                            ),
                          ],
                        )
                      else
                        Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: isPaused
                                    ? viewModel.resume
                                    : viewModel.pause,
                                icon: Icon(
                                  isPaused ? Icons.play_arrow : Icons.pause,
                                ),
                                label: Text(isPaused ? 'Resume' : 'Pause'),
                              ),
                            ),
                            const SizedBox(width: 10),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await viewModel.cancel();
                                if (context.mounted) {
                                  Navigator.of(context).pop();
                                }
                              },
                              icon: const Icon(Icons.close),
                              label: const Text('Cancel'),
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Cooking Stages',
                style: AppTheme.displayFont(fontSize: 18),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: session.stages.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final stage = entry.value;
                    final isDone = isAwaitingAck || idx < currentIdx;
                    final isCurrent = !isAwaitingAck && idx == currentIdx;

                    return ListTile(
                      leading: CircleAvatar(
                        radius: 14,
                        backgroundColor: isDone
                            ? AppTheme.mutedOlive
                            : (isCurrent
                                ? AppTheme.caramelOrange
                                : AppTheme.cream),
                        child: isDone
                            ? const Icon(Icons.check,
                                size: 16, color: Colors.white)
                            : Text(
                                '${idx + 1}',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: isCurrent
                                      ? Colors.white
                                      : AppTheme.mutedBrown,
                                ),
                              ),
                      ),
                      title: Text(
                        stage.name,
                        style: TextStyle(
                          fontWeight:
                              isCurrent ? FontWeight.w700 : FontWeight.w500,
                          color: isCurrent
                              ? AppTheme.caramelOrange
                              : AppTheme.darkBrown,
                        ),
                      ),
                      subtitle: Text(stage.notificationMessage),
                      trailing: Text(
                        '~${stage.durationMinutes}m',
                        style: AppTheme.timerFont(
                          fontSize: 13,
                          color: AppTheme.mutedBrown,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              if (session.uncertaintyNote.isNotEmpty) ...[
                const SizedBox(height: 14),
                Text(
                  'Estimate note: ${session.uncertaintyNote}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedBrown,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              if (session.safetyWarnings.isNotEmpty) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.caramelSoft,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: AppTheme.caramelRing.withValues(alpha: 0.5),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.shield_outlined,
                            size: 18,
                            color: AppTheme.caramelOrange,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Kitchen Safety & Readiness',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                              color: AppTheme.darkBrown,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ...session.safetyWarnings.map(
                        (w) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Text(
                            '• $w',
                            style: const TextStyle(
                              fontSize: 12,
                              color: AppTheme.darkBrown,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }
}
