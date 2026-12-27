class CookingStage {
  const CookingStage({
    required this.name,
    required this.durationSeconds,
    required this.notificationMessage,
    this.requiresAttention = false,
  });

  final String name;
  final int durationSeconds;
  final String notificationMessage;
  final bool requiresAttention;

  int get durationMinutes => (durationSeconds / 60).ceil();

  CookingStage copyWith({
    String? name,
    int? durationSeconds,
    String? notificationMessage,
    bool? requiresAttention,
  }) {
    return CookingStage(
      name: name ?? this.name,
      durationSeconds: durationSeconds ?? this.durationSeconds,
      notificationMessage: notificationMessage ?? this.notificationMessage,
      requiresAttention: requiresAttention ?? this.requiresAttention,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'durationSeconds': durationSeconds,
      'notificationMessage': notificationMessage,
      'requiresAttention': requiresAttention,
    };
  }

  factory CookingStage.fromMap(Map<String, dynamic> map) {
    return CookingStage(
      name: map['name'] as String? ?? 'Cooking',
      durationSeconds: (map['durationSeconds'] as num?)?.toInt() ?? 60,
      notificationMessage:
          map['notificationMessage'] as String? ?? 'Stage complete.',
      requiresAttention: map['requiresAttention'] as bool? ?? false,
    );
  }
}
