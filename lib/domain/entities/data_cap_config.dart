/// Period for the user's Data Cap Alert.
enum DataCapPeriod {
  daily('Daily'),
  monthly('Monthly');

  const DataCapPeriod(this.label);
  final String label;

  static DataCapPeriod fromName(String? name) {
    return DataCapPeriod.values.firstWhere(
      (e) => e.name == name,
      orElse: () => DataCapPeriod.monthly,
    );
  }
}

/// Configuration for the daily/monthly Data Cap Alert.
class DataCapConfig {
  const DataCapConfig({
    this.enabled = true,
    this.period = DataCapPeriod.monthly,
    this.limitMb = 10240, // 10 GB default
    this.alertThresholdPercent = 80,
  });

  final bool enabled;
  final DataCapPeriod period;
  final double limitMb;
  final int alertThresholdPercent;

  int get limitBytes => (limitMb * 1024 * 1024).round();

  double usageRatio(int usedBytes) {
    if (limitBytes <= 0) return 0;
    return (usedBytes / limitBytes).clamp(0.0, 1.5);
  }

  bool isWarningReached(int usedBytes) {
    if (!enabled || limitBytes <= 0) return false;
    return (usedBytes / limitBytes) * 100 >= alertThresholdPercent;
  }

  bool isLimitExceeded(int usedBytes) {
    if (!enabled || limitBytes <= 0) return false;
    return usedBytes >= limitBytes;
  }

  DataCapConfig copyWith({
    bool? enabled,
    DataCapPeriod? period,
    double? limitMb,
    int? alertThresholdPercent,
  }) {
    return DataCapConfig(
      enabled: enabled ?? this.enabled,
      period: period ?? this.period,
      limitMb: limitMb ?? this.limitMb,
      alertThresholdPercent:
          alertThresholdPercent ?? this.alertThresholdPercent,
    );
  }

  Map<String, dynamic> toJson() => {
        'enabled': enabled,
        'period': period.name,
        'limitMb': limitMb,
        'alertThresholdPercent': alertThresholdPercent,
      };

  factory DataCapConfig.fromJson(Map<String, dynamic> json) {
    return DataCapConfig(
      enabled: json['enabled'] as bool? ?? true,
      period: DataCapPeriod.fromName(json['period'] as String?),
      limitMb: (json['limitMb'] as num?)?.toDouble() ?? 10240,
      alertThresholdPercent:
          (json['alertThresholdPercent'] as num?)?.toInt() ?? 80,
    );
  }
}
