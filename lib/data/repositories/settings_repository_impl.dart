import '../../domain/entities/data_cap_config.dart';
import '../../domain/entities/speed_unit.dart';
import '../../domain/repositories/settings_repository.dart';
import '../datasources/local_storage_datasource.dart';

class SettingsRepositoryImpl implements SettingsRepository {
  SettingsRepositoryImpl(this._storage);

  final LocalStorageDataSource _storage;

  @override
  Future<AppSettings> loadSettings() => _storage.loadSettings();

  @override
  Future<void> saveSpeedUnit(SpeedUnit unit) => _storage.saveSpeedUnit(unit);

  @override
  Future<void> saveThemeModeIndex(int index) =>
      _storage.saveThemeModeIndex(index);

  @override
  Future<void> saveProThemeId(String themeId) =>
      _storage.saveProThemeId(themeId);

  @override
  Future<void> saveProUnlocked(bool unlocked) =>
      _storage.saveProUnlocked(unlocked);

  @override
  Future<void> saveProUnlockedUntil(DateTime? until) =>
      _storage.saveProUnlockedUntil(until);

  @override
  Future<void> saveBackgroundIndicatorEnabled(bool enabled) =>
      _storage.saveBackgroundIndicatorEnabled(enabled);

  @override
  Future<void> saveDataCapConfig(DataCapConfig config) =>
      _storage.saveDataCapConfig(config);
}
