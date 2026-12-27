import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/models/app_settings.dart';

class SettingsRepository {
  static const _kVoiceEnabled = 'voice_notifications_enabled';
  static const _kAlertVolume = 'alert_volume';
  static const _kRepeatInterval = 'repeat_alarm_interval_seconds';
  static const _kMaxRepeats = 'max_escalation_repeats';
  static const _kStoveType = 'default_stove_type';
  static const _kHeatLevel = 'default_heat_level';
  static const _kAiProvider = 'ai_provider';
  static const _kAiApiKey = 'ai_api_key';
  static const _kAiModel = 'ai_model';
  static const _kAiBaseUrl = 'ai_base_url';

  AppSettings _cached = const AppSettings();
  AppSettings get current => _cached;

  Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    _cached = AppSettings(
      voiceNotificationsEnabled: prefs.getBool(_kVoiceEnabled) ?? true,
      alertVolume: prefs.getDouble(_kAlertVolume) ?? 0.9,
      repeatAlarmIntervalSeconds: prefs.getInt(_kRepeatInterval) ?? 8,
      maxEscalationRepeats: prefs.getInt(_kMaxRepeats) ?? 20,
      defaultStoveType: StoveType.values.firstWhere(
        (e) => e.name == prefs.getString(_kStoveType),
        orElse: () => StoveType.gas,
      ),
      defaultHeatLevel: HeatLevel.values.firstWhere(
        (e) => e.name == prefs.getString(_kHeatLevel),
        orElse: () => HeatLevel.medium,
      ),
      aiProvider: AiProviderType.values.firstWhere(
        (e) => e.name == prefs.getString(_kAiProvider),
        orElse: () => AiProviderType.builtIn,
      ),
      aiApiKey: prefs.getString(_kAiApiKey) ?? '',
      aiModel: prefs.getString(_kAiModel) ?? 'gemini-2.5-flash',
      aiBaseUrl: prefs.getString(_kAiBaseUrl) ?? 'https://api.openai.com/v1',
    );
    return _cached;
  }

  Future<void> save(AppSettings settings) async {
    _cached = settings;
    final prefs = await SharedPreferences.getInstance();
    await Future.wait([
      prefs.setBool(_kVoiceEnabled, settings.voiceNotificationsEnabled),
      prefs.setDouble(_kAlertVolume, settings.alertVolume),
      prefs.setInt(_kRepeatInterval, settings.repeatAlarmIntervalSeconds),
      prefs.setInt(_kMaxRepeats, settings.maxEscalationRepeats),
      prefs.setString(_kStoveType, settings.defaultStoveType.name),
      prefs.setString(_kHeatLevel, settings.defaultHeatLevel.name),
      prefs.setString(_kAiProvider, settings.aiProvider.name),
      prefs.setString(_kAiApiKey, settings.aiApiKey),
      prefs.setString(_kAiModel, settings.aiModel),
      prefs.setString(_kAiBaseUrl, settings.aiBaseUrl),
    ]);
  }
}
