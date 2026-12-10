import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../core/constants/app_constants.dart';
import '../../domain/entities/data_cap_config.dart';
import '../../domain/entities/speed_test_result.dart';
import '../../domain/entities/speed_unit.dart';
import '../../domain/repositories/settings_repository.dart';

/// Local key-value persistence backed by [SharedPreferences].
/// Works identically across Android, iOS, and Web.
class LocalStorageDataSource {
  SharedPreferences? _prefs;

  Future<SharedPreferences> get _instance async {
    return _prefs ??= await SharedPreferences.getInstance();
  }

  Future<AppSettings> loadSettings() async {
    final prefs = await _instance;
    final unit = SpeedUnit.fromStorageKey(
      prefs.getString(AppConstants.keySpeedUnit),
    );
    final themeModeIndex = prefs.getInt(AppConstants.keyThemeMode) ?? 0;
    final proThemeId =
        prefs.getString(AppConstants.keyProThemeId) ?? 'netwatch_pulse';
    final isProUnlocked =
        prefs.getBool(AppConstants.keyIsProUnlocked) ?? false;
    final proUntilMs = prefs.getInt(AppConstants.keyProUnlockedUntil);
    final proUnlockedUntil = proUntilMs != null
        ? DateTime.fromMillisecondsSinceEpoch(proUntilMs)
        : null;
    final backgroundIndicatorEnabled =
        prefs.getBool(AppConstants.keyBackgroundIndicator) ?? false;

    DataCapConfig dataCap = const DataCapConfig();
    final capJson = prefs.getString(AppConstants.keyDataCapConfig);
    if (capJson != null && capJson.isNotEmpty) {
      try {
        final map = jsonDecode(capJson) as Map<String, dynamic>;
        dataCap = DataCapConfig.fromJson(map);
      } catch (_) {
        dataCap = const DataCapConfig();
      }
    }

    return AppSettings(
      speedUnit: unit,
      themeModeIndex: themeModeIndex,
      proThemeId: proThemeId,
      isProUnlocked: isProUnlocked,
      proUnlockedUntil: proUnlockedUntil,
      backgroundIndicatorEnabled: backgroundIndicatorEnabled,
      dataCap: dataCap,
    );
  }

  Future<void> saveSpeedUnit(SpeedUnit unit) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keySpeedUnit, unit.storageKey);
  }

  Future<void> saveThemeModeIndex(int index) async {
    final prefs = await _instance;
    await prefs.setInt(AppConstants.keyThemeMode, index);
  }

  Future<void> saveProThemeId(String themeId) async {
    final prefs = await _instance;
    await prefs.setString(AppConstants.keyProThemeId, themeId);
  }

  Future<void> saveProUnlocked(bool unlocked) async {
    final prefs = await _instance;
    await prefs.setBool(AppConstants.keyIsProUnlocked, unlocked);
  }

  Future<void> saveProUnlockedUntil(DateTime? until) async {
    final prefs = await _instance;
    if (until == null) {
      await prefs.remove(AppConstants.keyProUnlockedUntil);
    } else {
      await prefs.setInt(
        AppConstants.keyProUnlockedUntil,
        until.millisecondsSinceEpoch,
      );
    }
  }

  Future<void> saveBackgroundIndicatorEnabled(bool enabled) async {
    final prefs = await _instance;
    await prefs.setBool(AppConstants.keyBackgroundIndicator, enabled);
  }

  Future<void> saveDataCapConfig(DataCapConfig config) async {
    final prefs = await _instance;
    await prefs.setString(
      AppConstants.keyDataCapConfig,
      jsonEncode(config.toJson()),
    );
  }

  Future<List<SpeedTestResult>> loadSpeedTestHistory() async {
    final prefs = await _instance;
    final raw = prefs.getString(AppConstants.keySpeedTestHistory);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .whereType<Map<String, dynamic>>()
          .map(SpeedTestResult.fromJson)
          .toList()
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    } catch (_) {
      return [];
    }
  }

  Future<void> saveSpeedTestHistory(List<SpeedTestResult> items) async {
    final prefs = await _instance;
    final trimmed = items.take(AppConstants.maxHistoryItems).toList();
    final encoded = jsonEncode(trimmed.map((e) => e.toJson()).toList());
    await prefs.setString(AppConstants.keySpeedTestHistory, encoded);
  }

  Future<({int mobileBytes, int wifiBytes})> loadManualDataUsage() async {
    final prefs = await _instance;
    return (
      mobileBytes: prefs.getInt(AppConstants.keyManualMobileBytes) ?? 0,
      wifiBytes: prefs.getInt(AppConstants.keyManualWifiBytes) ?? 0,
    );
  }

  Future<void> saveManualDataUsage({
    required int mobileBytes,
    required int wifiBytes,
  }) async {
    final prefs = await _instance;
    await prefs.setInt(AppConstants.keyManualMobileBytes, mobileBytes);
    await prefs.setInt(AppConstants.keyManualWifiBytes, wifiBytes);
  }
}
