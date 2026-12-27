import 'package:flutter/material.dart';
import 'package:smart_kitchen_alarm/domain/models/app_settings.dart';
import 'package:smart_kitchen_alarm/ui/core/app_theme.dart';
import '../view_models/settings_view_model.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.viewModel,
  });

  final SettingsViewModel viewModel;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _apiKeyCtrl;
  late final TextEditingController _modelCtrl;
  late final TextEditingController _baseUrlCtrl;

  @override
  void initState() {
    super.initState();
    final s = widget.viewModel.settings;
    _apiKeyCtrl = TextEditingController(text: s.aiApiKey);
    _modelCtrl = TextEditingController(text: s.aiModel);
    _baseUrlCtrl = TextEditingController(text: s.aiBaseUrl);
  }

  @override
  void dispose() {
    _apiKeyCtrl.dispose();
    _modelCtrl.dispose();
    _baseUrlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: widget.viewModel,
          builder: (context, _) {
            final s = widget.viewModel.settings;
            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
              children: [
                Text('Settings', style: AppTheme.displayFont(fontSize: 28)),
                const SizedBox(height: 4),
                const Text(
                  'Tailor voice cues, reminders, and AI cooking intelligence.',
                  style: TextStyle(fontSize: 14, color: AppTheme.mutedBrown),
                ),
                const SizedBox(height: 22),
                const _SectionHeader('Voice & Notifications'),
                Card(
                  child: Column(
                    children: [
                      SwitchListTile(
                        title: const Text('Voice announcements'),
                        subtitle: const Text(
                          'Speak stage transitions aloud hands-free.',
                        ),
                        activeColor: Colors.white,
                        activeTrackColor: AppTheme.caramelOrange,
                        value: s.voiceNotificationsEnabled,
                        onChanged: (val) => widget.viewModel.update(
                          s.copyWith(voiceNotificationsEnabled: val),
                        ),
                      ),
                      const Divider(height: 1, color: AppTheme.softBeige),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                        child: Row(
                          children: [
                            const Text('Alert Volume'),
                            const Spacer(),
                            Text('${(s.alertVolume * 100).round()}%'),
                          ],
                        ),
                      ),
                      Slider(
                        value: s.alertVolume,
                        activeColor: AppTheme.caramelOrange,
                        min: 0.1,
                        max: 1.0,
                        divisions: 9,
                        onChanged: (val) => widget.viewModel.update(
                          s.copyWith(alertVolume: val),
                        ),
                      ),
                      const Divider(height: 1, color: AppTheme.softBeige),
                      ListTile(
                        title: const Text('Repeated alarm interval'),
                        trailing: DropdownButton<int>(
                          value: const [5, 8, 10, 20, 45, 60]
                                  .contains(s.repeatAlarmIntervalSeconds)
                              ? s.repeatAlarmIntervalSeconds
                              : 8,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(value: 5, child: Text('Every 5s')),
                            DropdownMenuItem(value: 8, child: Text('Every 8s')),
                            DropdownMenuItem(
                                value: 10, child: Text('Every 10s')),
                            DropdownMenuItem(
                                value: 20, child: Text('Every 20s')),
                            DropdownMenuItem(
                                value: 45, child: Text('Every 45s')),
                            DropdownMenuItem(
                                value: 60, child: Text('Every 1m')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              widget.viewModel.update(
                                s.copyWith(repeatAlarmIntervalSeconds: val),
                              );
                            }
                          },
                        ),
                      ),
                      const Divider(height: 1, color: AppTheme.softBeige),
                      ListTile(
                        title: const Text('Max escalation repeats'),
                        trailing: DropdownButton<int>(
                          value: const [5, 10, 20, 50]
                                  .contains(s.maxEscalationRepeats)
                              ? s.maxEscalationRepeats
                              : 20,
                          underline: const SizedBox.shrink(),
                          items: const [
                            DropdownMenuItem(value: 5, child: Text('5 times')),
                            DropdownMenuItem(
                                value: 10, child: Text('10 times')),
                            DropdownMenuItem(
                                value: 20, child: Text('20 times')),
                            DropdownMenuItem(
                                value: 50, child: Text('50 times')),
                          ],
                          onChanged: (val) {
                            if (val != null) {
                              widget.viewModel.update(
                                s.copyWith(maxEscalationRepeats: val),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionHeader('Default Cooking Preferences'),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        title: const Text('Stove Type'),
                        trailing: DropdownButton<StoveType>(
                          value: s.defaultStoveType,
                          underline: const SizedBox.shrink(),
                          items: StoveType.values
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e.label),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              widget.viewModel.update(
                                s.copyWith(defaultStoveType: val),
                              );
                            }
                          },
                        ),
                      ),
                      const Divider(height: 1, color: AppTheme.softBeige),
                      ListTile(
                        title: const Text('Default Heat Level'),
                        trailing: DropdownButton<HeatLevel>(
                          value: s.defaultHeatLevel,
                          underline: const SizedBox.shrink(),
                          items: HeatLevel.values
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e.label),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              widget.viewModel.update(
                                s.copyWith(defaultHeatLevel: val),
                              );
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const _SectionHeader('AI Intelligence Configuration'),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        DropdownButtonFormField<AiProviderType>(
                          value: s.aiProvider,
                          decoration: const InputDecoration(
                            labelText: 'AI Provider',
                          ),
                          items: AiProviderType.values
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e,
                                  child: Text(e.label),
                                ),
                              )
                              .toList(),
                          onChanged: (val) {
                            if (val != null) {
                              widget.viewModel.update(
                                s.copyWith(aiProvider: val),
                              );
                            }
                          },
                        ),
                        if (s.aiProvider != AiProviderType.builtIn) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _apiKeyCtrl,
                            obscureText: true,
                            decoration: const InputDecoration(
                              labelText: 'API Key',
                              hintText: 'Enter your API key',
                            ),
                            onChanged: (val) => widget.viewModel.update(
                              s.copyWith(aiApiKey: val),
                            ),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _modelCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Model Name',
                              hintText: 'e.g., gemini-2.5-flash or gpt-4o-mini',
                            ),
                            onChanged: (val) => widget.viewModel.update(
                              s.copyWith(aiModel: val),
                            ),
                          ),
                        ],
                        if (s.aiProvider ==
                            AiProviderType.openAiCompatible) ...[
                          const SizedBox(height: 12),
                          TextField(
                            controller: _baseUrlCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Base URL',
                              hintText: 'https://api.openai.com/v1',
                            ),
                            onChanged: (val) => widget.viewModel.update(
                              s.copyWith(aiBaseUrl: val),
                            ),
                          ),
                        ],
                        const SizedBox(height: 10),
                        const Text(
                          'If offline or if no API key is configured, the app automatically uses the Built-in Smart Engine.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.mutedBrown,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Center(
                  child: Column(
                    children: [
                      Text(
                        'Attention - Is All You Need',
                        style: AppTheme.displayFont(
                          fontSize: 15,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'Your Intelligent Companion for Everything Cooking',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.mutedBrown,
                        ),
                      ),
                    ],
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(this.title);
  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppTheme.mutedBrown,
        ),
      ),
    );
  }
}
