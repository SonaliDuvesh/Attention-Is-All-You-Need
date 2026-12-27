import 'package:flutter/material.dart';

import 'package:smart_kitchen_alarm/data/models/ai_cooking_response.dart';
import 'package:smart_kitchen_alarm/ui/core/app_theme.dart';

class ClarificationDialog extends StatefulWidget {
  const ClarificationDialog({
    super.key,
    required this.response,
  });

  final AiCookingResponse response;

  @override
  State<ClarificationDialog> createState() => _ClarificationDialogState();
}

class _ClarificationDialogState extends State<ClarificationDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Quick question about ${widget.response.dish}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'A little more detail helps me estimate the cooking stages accurately:',
              style: TextStyle(fontSize: 13, color: AppTheme.mutedText),
            ),
            const SizedBox(height: 12),
            ...widget.response.clarificationQuestions.map(
              (q) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ',
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Expanded(child: Text(q)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _controller,
              autofocus: true,
              textInputAction: TextInputAction.done,
              onSubmitted: (value) {
                if (value.trim().isNotEmpty) {
                  Navigator.of(context).pop(value.trim());
                }
              },
              decoration: const InputDecoration(
                hintText: 'e.g., Pressure cooker, soaked dal',
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(null),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final text = _controller.text.trim();
            Navigator.of(context).pop(text.isEmpty ? 'Standard' : text);
          },
          child: const Text('Continue'),
        ),
      ],
    );
  }
}

class PlanConfirmationSheet extends StatefulWidget {
  const PlanConfirmationSheet({
    super.key,
    required this.response,
  });

  final AiCookingResponse response;

  @override
  State<PlanConfirmationSheet> createState() => _PlanConfirmationSheetState();
}

class _PlanConfirmationSheetState extends State<PlanConfirmationSheet> {
  late int _minutes;

  @override
  void initState() {
    super.initState();
    _minutes = widget.response.estimatedTotalMinutes;
  }

  @override
  Widget build(BuildContext context) {
    final resp = widget.response;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          resp.dish,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            color: AppTheme.charcoal,
                          ),
                        ),
                        Text(
                          '${resp.quantity} • ${resp.method}',
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(null),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppTheme.primaryTerracotta.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Estimated Duration',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.mutedText,
                          ),
                        ),
                        Text(
                          'Adjust manually if needed',
                          style: TextStyle(
                            fontSize: 11,
                            color: AppTheme.mutedText,
                          ),
                        ),
                      ],
                    ),
                    const Spacer(),
                    IconButton.outlined(
                      onPressed: _minutes > 1
                          ? () => setState(() => _minutes -= 1)
                          : null,
                      icon: const Icon(Icons.remove, size: 18),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        '$_minutes min',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.primaryTerracotta,
                        ),
                      ),
                    ),
                    IconButton.outlined(
                      onPressed: () => setState(() => _minutes += 1),
                      icon: const Icon(Icons.add, size: 18),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Cooking Stages',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.charcoal,
                ),
              ),
              const SizedBox(height: 8),
              ...resp.stages.asMap().entries.map((entry) {
                final idx = entry.key + 1;
                final st = entry.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 11,
                        backgroundColor:
                            AppTheme.sageGreen.withValues(alpha: 0.15),
                        child: Text(
                          '$idx',
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.sageGreen,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          st.name,
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ),
                      Text(
                        '~${st.durationMinutes} min',
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.mutedText,
                        ),
                      ),
                    ],
                  ),
                );
              }),
              if (resp.uncertaintyNote.isNotEmpty) ...[
                const SizedBox(height: 10),
                Text(
                  'Note: ${resp.uncertaintyNote}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppTheme.mutedText,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
              if (resp.safetyWarnings.isNotEmpty) ...[
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppTheme.secondaryAmber.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: resp.safetyWarnings
                        .map(
                          (w) => Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(
                                Icons.warning_amber_rounded,
                                size: 16,
                                color: AppTheme.secondaryAmber,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  w,
                                  style: const TextStyle(fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
              ],
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => Navigator.of(context).pop(_minutes),
                  icon: const Icon(Icons.timer_outlined),
                  label: const Text('Start Cooking Timer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
