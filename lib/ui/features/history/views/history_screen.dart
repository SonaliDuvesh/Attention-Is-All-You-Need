import 'package:flutter/material.dart';
import 'package:smart_kitchen_alarm/domain/models/cooking_session.dart';
import 'package:smart_kitchen_alarm/ui/core/app_theme.dart';
import 'package:smart_kitchen_alarm/ui/core/time_formatter.dart';
import '../view_models/history_view_model.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    required this.viewModel,
    required this.onReusePrompt,
  });

  final HistoryViewModel viewModel;
  final void Function(String prompt) onReusePrompt;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  @override
  void initState() {
    super.initState();
    widget.viewModel.load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final items = widget.viewModel.items;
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
                                'Cooking History',
                                style: AppTheme.displayFont(fontSize: 28),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Reuse past dishes with one tap.',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: AppTheme.mutedBrown,
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (items.isNotEmpty)
                          IconButton(
                            tooltip: 'Clear History',
                            onPressed: widget.viewModel.clearAll,
                            icon: const Icon(
                              Icons.delete_sweep_outlined,
                              color: AppTheme.mutedBrown,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (widget.viewModel.isLoading)
                  const SliverFillRemaining(
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (items.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(32),
                        child: Text(
                          'No completed cooking sessions yet.',
                          style: TextStyle(color: AppTheme.mutedBrown),
                        ),
                      ),
                    ),
                  )
                else
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                    sliver: SliverList.builder(
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final item = items[index];
                        final isCancelled =
                            item.status == CookingSessionStatus.cancelled;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppTheme.cream,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  color: AppTheme.cardSurface,
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.restaurant_menu_rounded,
                                  color: AppTheme.caramelOrange,
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.dishName,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.darkBrown,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${TimeFormatter.formatMinutesLabel(item.totalDurationSeconds)} • ${item.method}'
                                      '${isCancelled ? ' (Cancelled)' : ''}',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        color: AppTheme.mutedBrown,
                                      ),
                                    ),
                                    Text(
                                      TimeFormatter.formatTimestamp(
                                        item.completedAtMs ?? item.createdAtMs,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: AppTheme.mutedBrown,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.icon(
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppTheme.cardSurface,
                                  foregroundColor: AppTheme.darkBrown,
                                  elevation: 0,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 10,
                                  ),
                                ),
                                onPressed: () {
                                  final prompt = item.originalPrompt.isNotEmpty
                                      ? item.originalPrompt
                                      : item.dishName;
                                  widget.onReusePrompt(prompt);
                                },
                                icon: const Icon(Icons.replay, size: 16),
                                label: const Text('Reuse'),
                              ),
                            ],
                          ),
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
