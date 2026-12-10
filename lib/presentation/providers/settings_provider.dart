import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/pro_theme_palette.dart';
import '../../data/datasources/android_traffic_bridge.dart';
import '../../data/datasources/local_storage_datasource.dart';
import '../../data/datasources/speed_test_engine.dart';
import '../../data/repositories/settings_repository_impl.dart';
import '../../data/repositories/speed_test_repository_impl.dart';
import '../../data/repositories/traffic_repository_impl.dart';
import '../../domain/entities/data_cap_config.dart';
import '../../domain/entities/speed_unit.dart';
import '../../domain/repositories/settings_repository.dart';
import '../../domain/repositories/speed_test_repository.dart';
import '../../domain/repositories/traffic_repository.dart';

// --- Core Dependency Providers ---

final localStorageProvider = Provider<LocalStorageDataSource>((ref) {
  return LocalStorageDataSource();
});

final androidTrafficBridgeProvider = Provider<AndroidTrafficBridge>((ref) {
  return AndroidTrafficBridge();
});

final speedTestEngineProvider = Provider<SpeedTestEngine>((ref) {
  return SpeedTestEngine();
});

final settingsRepositoryProvider = Provider<SettingsRepository>((ref) {
  return SettingsRepositoryImpl(ref.watch(localStorageProvider));
});

final trafficRepositoryProvider = Provider<TrafficRepository>((ref) {
  return TrafficRepositoryImpl(
    ref.watch(androidTrafficBridgeProvider),
    ref.watch(localStorageProvider),
  );
});

final speedTestRepositoryProvider = Provider<SpeedTestRepository>((ref) {
  return SpeedTestRepositoryImpl(
    ref.watch(speedTestEngineProvider),
    ref.watch(localStorageProvider),
  );
});

// --- Settings StateNotifier ---

class SettingsNotifier extends StateNotifier<AppSettings> {
  SettingsNotifier(this._settingsRepo, this._trafficRepo)
      : super(const AppSettings()) {
    _load();
  }

  final SettingsRepository _settingsRepo;
  final TrafficRepository _trafficRepo;
  Timer? _proExpiryTimer;

  Future<void> _load() async {
    final loaded = await _settingsRepo.loadSettings();
    final serviceRunning = await _trafficRepo.isBackgroundMonitorRunning();
    state = loaded.copyWith(
      backgroundIndicatorEnabled:
          serviceRunning || loaded.backgroundIndicatorEnabled,
    );
    _scheduleProExpiryCheck(loaded.proUnlockedUntil);
  }

  void _scheduleProExpiryCheck(DateTime? until) {
    _proExpiryTimer?.cancel();
    if (until == null) return;
    final remaining = until.difference(DateTime.now());
    if (remaining.isNegative) {
      state = state.copyWith(clearProUnlockedUntil: true);
      return;
    }
    _proExpiryTimer = Timer(remaining + const Duration(seconds: 1), () {
      state = state.copyWith(clearProUnlockedUntil: true);
      _settingsRepo.saveProUnlockedUntil(null);
    });
  }

  @override
  void dispose() {
    _proExpiryTimer?.cancel();
    super.dispose();
  }

  Future<void> setSpeedUnit(SpeedUnit unit) async {
    state = state.copyWith(speedUnit: unit);
    await _settingsRepo.saveSpeedUnit(unit);
    await _trafficRepo.updateNativeSpeedUnit(unit);
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    final index = switch (mode) {
      ThemeMode.system => 0,
      ThemeMode.light => 1,
      ThemeMode.dark => 2,
    };
    state = state.copyWith(themeModeIndex: index);
    await _settingsRepo.saveThemeModeIndex(index);
  }

  Future<void> selectProTheme(String themeId) async {
    final palette = ProThemePalette.byId(themeId);
    if (palette.isProOnly && !state.isProActive) return;
    state = state.copyWith(proThemeId: themeId);
    await _settingsRepo.saveProThemeId(themeId);
  }

  /// Grants a 24-hour ad-free & custom theme Pro pass via Rewarded Video Ad.
  Future<void> unlockProFor24Hours() async {
    final until = DateTime.now().add(const Duration(hours: 24));
    state = state.copyWith(proUnlockedUntil: until);
    await _settingsRepo.saveProUnlockedUntil(until);
    _scheduleProExpiryCheck(until);
  }

  Future<void> setBackgroundIndicator(bool enabled) async {
    if (enabled) {
      final hasNotif = await _trafficRepo.hasNotificationPermission();
      if (!hasNotif) {
        await _trafficRepo.requestNotificationPermission();
      }
      final started =
          await _trafficRepo.startBackgroundMonitor(state.speedUnit);
      state = state.copyWith(backgroundIndicatorEnabled: started);
      await _settingsRepo.saveBackgroundIndicatorEnabled(started);
    } else {
      await _trafficRepo.stopBackgroundMonitor();
      state = state.copyWith(backgroundIndicatorEnabled: false);
      await _settingsRepo.saveBackgroundIndicatorEnabled(false);
    }
  }

  Future<void> updateDataCap(DataCapConfig config) async {
    state = state.copyWith(dataCap: config);
    await _settingsRepo.saveDataCapConfig(config);
  }
}

final settingsProvider =
    StateNotifierProvider<SettingsNotifier, AppSettings>((ref) {
  return SettingsNotifier(
    ref.watch(settingsRepositoryProvider),
    ref.watch(trafficRepositoryProvider),
  );
});

final activeThemeModeProvider = Provider<ThemeMode>((ref) {
  final index = ref.watch(settingsProvider.select((s) => s.themeModeIndex));
  return switch (index) {
    1 => ThemeMode.light,
    2 => ThemeMode.dark,
    _ => ThemeMode.system,
  };
});

final activePaletteProvider = Provider<ProThemePalette>((ref) {
  final settings = ref.watch(settingsProvider);
  final palette = ProThemePalette.byId(settings.proThemeId);
  if (palette.isProOnly && !settings.isProActive) {
    return ProThemePalette.all.first;
  }
  return palette;
});
