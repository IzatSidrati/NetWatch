import '../entities/data_cap_config.dart';
import '../entities/speed_unit.dart';

/// Persisted user preferences and Pro state.
class AppSettings {
  const AppSettings({
    this.speedUnit = SpeedUnit.bitsPerSecond,
    this.themeModeIndex = 0, // 0: system, 1: light, 2: dark
    this.proThemeId = 'netwatch_pulse',
    this.isProUnlocked = false,
    this.proUnlockedUntil,
    this.backgroundIndicatorEnabled = false,
    this.dataCap = const DataCapConfig(),
  });

  final SpeedUnit speedUnit;
  final int themeModeIndex;
  final String proThemeId;
  final bool isProUnlocked;
  final DateTime? proUnlockedUntil;
  final bool backgroundIndicatorEnabled;
  final DataCapConfig dataCap;

  /// True when Pro is permanently unlocked or a 24-hour Rewarded Pass is active.
  bool get isProActive {
    if (isProUnlocked) return true;
    final until = proUnlockedUntil;
    return until != null && until.isAfter(DateTime.now());
  }

  /// Remaining duration of the active 24-hour Pro pass, or null if expired.
  Duration? get proRemainingDuration {
    final until = proUnlockedUntil;
    if (until == null) return null;
    final diff = until.difference(DateTime.now());
    return diff.isNegative ? null : diff;
  }

  /// Human-readable remaining time, e.g. `23h 45m left`.
  String get proRemainingLabel {
    final rem = proRemainingDuration;
    if (rem == null) return '';
    final hours = rem.inHours;
    final minutes = rem.inMinutes.remainder(60);
    if (hours > 0) return '${hours}h ${minutes}m left';
    return '${minutes.clamp(1, 59)}m left';
  }

  AppSettings copyWith({
    SpeedUnit? speedUnit,
    int? themeModeIndex,
    String? proThemeId,
    bool? isProUnlocked,
    DateTime? proUnlockedUntil,
    bool clearProUnlockedUntil = false,
    bool? backgroundIndicatorEnabled,
    DataCapConfig? dataCap,
  }) {
    return AppSettings(
      speedUnit: speedUnit ?? this.speedUnit,
      themeModeIndex: themeModeIndex ?? this.themeModeIndex,
      proThemeId: proThemeId ?? this.proThemeId,
      isProUnlocked: isProUnlocked ?? this.isProUnlocked,
      proUnlockedUntil: clearProUnlockedUntil
          ? null
          : (proUnlockedUntil ?? this.proUnlockedUntil),
      backgroundIndicatorEnabled:
          backgroundIndicatorEnabled ?? this.backgroundIndicatorEnabled,
      dataCap: dataCap ?? this.dataCap,
    );
  }
}

/// Repository contract for loading and persisting app settings.
abstract class SettingsRepository {
  Future<AppSettings> loadSettings();
  Future<void> saveSpeedUnit(SpeedUnit unit);
  Future<void> saveThemeModeIndex(int index);
  Future<void> saveProThemeId(String themeId);
  Future<void> saveProUnlocked(bool unlocked);
  Future<void> saveProUnlockedUntil(DateTime? until);
  Future<void> saveBackgroundIndicatorEnabled(bool enabled);
  Future<void> saveDataCapConfig(DataCapConfig config);
}
