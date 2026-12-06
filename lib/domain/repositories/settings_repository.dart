import '../entities/data_cap_config.dart';
import '../entities/speed_unit.dart';

/// Persisted user preferences and Pro state.
class AppSettings {
  const AppSettings({
    this.speedUnit = SpeedUnit.bitsPerSecond,
    this.themeModeIndex = 0, // 0: system, 1: light, 2: dark
    this.proThemeId = 'netwatch_pulse',
    this.isProUnlocked = false,
    this.backgroundIndicatorEnabled = false,
    this.dataCap = const DataCapConfig(),
  });

  final SpeedUnit speedUnit;
  final int themeModeIndex;
  final String proThemeId;
  final bool isProUnlocked;
  final bool backgroundIndicatorEnabled;
  final DataCapConfig dataCap;

  AppSettings copyWith({
    SpeedUnit? speedUnit,
    int? themeModeIndex,
    String? proThemeId,
    bool? isProUnlocked,
    bool? backgroundIndicatorEnabled,
    DataCapConfig? dataCap,
  }) {
    return AppSettings(
      speedUnit: speedUnit ?? this.speedUnit,
      themeModeIndex: themeModeIndex ?? this.themeModeIndex,
      proThemeId: proThemeId ?? this.proThemeId,
      isProUnlocked: isProUnlocked ?? this.isProUnlocked,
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
  Future<void> saveBackgroundIndicatorEnabled(bool enabled);
  Future<void> saveDataCapConfig(DataCapConfig config);
}
