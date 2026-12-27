enum AiProviderType {
  builtIn('Built-in Smart Engine'),
  gemini('Google Gemini API'),
  openAiCompatible('OpenAI-Compatible API');

  const AiProviderType(this.label);
  final String label;
}

enum StoveType {
  gas('Gas Stove'),
  induction('Induction Cooktop');

  const StoveType(this.label);
  final String label;
}

enum HeatLevel {
  low('Low'),
  medium('Medium'),
  high('High');

  const HeatLevel(this.label);
  final String label;
}

class AppSettings {
  const AppSettings({
    this.voiceNotificationsEnabled = true,
    this.alertVolume = 0.9,
    this.repeatAlarmIntervalSeconds = 8,
    this.maxEscalationRepeats = 20,
    this.defaultStoveType = StoveType.gas,
    this.defaultHeatLevel = HeatLevel.medium,
    this.aiProvider = AiProviderType.builtIn,
    this.aiApiKey = '',
    this.aiModel = 'gemini-2.5-flash',
    this.aiBaseUrl = 'https://api.openai.com/v1',
  });

  final bool voiceNotificationsEnabled;
  final double alertVolume;
  final int repeatAlarmIntervalSeconds;
  final int maxEscalationRepeats;
  final StoveType defaultStoveType;
  final HeatLevel defaultHeatLevel;
  final AiProviderType aiProvider;
  final String aiApiKey;
  final String aiModel;
  final String aiBaseUrl;

  AppSettings copyWith({
    bool? voiceNotificationsEnabled,
    double? alertVolume,
    int? repeatAlarmIntervalSeconds,
    int? maxEscalationRepeats,
    StoveType? defaultStoveType,
    HeatLevel? defaultHeatLevel,
    AiProviderType? aiProvider,
    String? aiApiKey,
    String? aiModel,
    String? aiBaseUrl,
  }) {
    return AppSettings(
      voiceNotificationsEnabled:
          voiceNotificationsEnabled ?? this.voiceNotificationsEnabled,
      alertVolume: alertVolume ?? this.alertVolume,
      repeatAlarmIntervalSeconds:
          repeatAlarmIntervalSeconds ?? this.repeatAlarmIntervalSeconds,
      maxEscalationRepeats: maxEscalationRepeats ?? this.maxEscalationRepeats,
      defaultStoveType: defaultStoveType ?? this.defaultStoveType,
      defaultHeatLevel: defaultHeatLevel ?? this.defaultHeatLevel,
      aiProvider: aiProvider ?? this.aiProvider,
      aiApiKey: aiApiKey ?? this.aiApiKey,
      aiModel: aiModel ?? this.aiModel,
      aiBaseUrl: aiBaseUrl ?? this.aiBaseUrl,
    );
  }
}
