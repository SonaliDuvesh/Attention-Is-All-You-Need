import 'package:flutter/material.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_session.dart';
import 'package:smart_kitchen_alarm/ui/core/app_theme.dart';
import 'package:smart_kitchen_alarm/ui/core/time_formatter.dart';

class SessionCard extends StatelessWidget {
  const SessionCard({
    super.key,
    required this.session,
    required this.onTap,
    required this.onPause,
    required this.onResume,
    required this.onAcknowledge,
    required this.onSnooze,
    required this.onCancel,
  });

  final CookingSession session;
  final VoidCallback onTap;
  final VoidCallback onPause;
  final VoidCallback onResume;
  final VoidCallback onAcknowledge;
  final VoidCallback onSnooze;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final remaining = session.computeRemainingSeconds(now);
    final stageIndex = session.computeCurrentStageIndex(now);
    final currentStage =
        session.stages.isNotEmpty ? session.stages[stageIndex] : null;
    final progress = session.computeProgress(now);
    final isAwaitingAck = session.status == CookingSessionStatus.awaitingAck;
    final isPaused = session.status == CookingSessionStatus.paused;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(
          color: isAwaitingAck
              ? AppTheme.alertRed.withValues(alpha: 0.75)
              : AppTheme.softBeige,
          width: isAwaitingAck ? 1.8 : 1,
        ),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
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
                            Flexible(
                              child: Text(
                                session.dishName,
                                style: const TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.darkBrown,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            if (isPaused)
                              const _StatusChip(
                                label: 'PAUSED',
                                color: AppTheme.caramelOrange,
                              )
                            else if (isAwaitingAck)
                              const _StatusChip(
                                label: 'READY!',
                                color: AppTheme.alertRed,
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${session.quantity} • ${session.method}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.mutedBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    isAwaitingAck
                        ? '00:00'
                        : TimeFormatter.formatCountdown(remaining),
                    style: AppTheme.timerFont(
                      fontSize: 24,
                      color: isAwaitingAck
                          ? AppTheme.alertRed
                          : (isPaused
                              ? AppTheme.caramelOrange
                              : AppTheme.darkBrown),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: isAwaitingAck ? 1.0 : progress,
                  minHeight: 7,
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
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    isAwaitingAck
                        ? Icons.notifications_active
                        : Icons.local_fire_department_outlined,
                    size: 16,
                    color: isAwaitingAck
                        ? AppTheme.alertRed
                        : AppTheme.caramelOrange,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      isAwaitingAck
                          ? session.completionMessage
                          : (currentStage != null
                              ? 'Stage ${stageIndex + 1}/${session.stages.length}: ${currentStage.name}'
                              : 'Cooking'),
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight:
                            isAwaitingAck ? FontWeight.w700 : FontWeight.w500,
                        color: isAwaitingAck
                            ? AppTheme.alertRed
                            : AppTheme.darkBrown,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isAwaitingAck)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppTheme.alertRed,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                        ),
                        onPressed: onAcknowledge,
                        icon: const Icon(Icons.check_circle_outline, size: 18),
                        label: const Text('Stop Alarm'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    OutlinedButton.icon(
                      onPressed: onSnooze,
                      icon: const Icon(Icons.snooze, size: 18),
                      label: const Text('+2 min'),
                    ),
                  ],
                )
              else
                Row(
                  children: [
                    OutlinedButton.icon(
                      onPressed: isPaused ? onResume : onPause,
                      icon: Icon(
                        isPaused ? Icons.play_arrow : Icons.pause,
                        size: 18,
                      ),
                      label: Text(isPaused ? 'Resume' : 'Pause'),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: onCancel,
                      style: TextButton.styleFrom(
                        foregroundColor: AppTheme.mutedBrown,
                      ),
                      icon: const Icon(Icons.close, size: 18),
                      label: const Text('Cancel'),
                    ),
                    const Spacer(),
                    const Icon(
                      Icons.chevron_right,
                      color: AppTheme.mutedBrown,
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }
}
