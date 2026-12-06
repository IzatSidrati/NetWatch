import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/platform_info.dart';
import '../../domain/entities/app_data_usage.dart';
import '../../domain/entities/daily_data_usage.dart';
import '../../domain/repositories/traffic_repository.dart';
import 'settings_provider.dart';

class DataUsageState {
  const DataUsageState({
    this.isLoading = false,
    this.hasUsagePermission = false,
    this.dailyUsage = const [],
    this.appUsage = const [],
    this.manualMobileBytes = 0,
    this.manualWifiBytes = 0,
  });

  final bool isLoading;
  final bool hasUsagePermission;
  final List<DailyDataUsage> dailyUsage;
  final List<AppDataUsage> appUsage;
  final int manualMobileBytes;
  final int manualWifiBytes;

  int get totalMobileBytes {
    if (PlatformInfo.supportsNativeTrafficMonitor && dailyUsage.isNotEmpty) {
      return dailyUsage.fold(0, (sum, d) => sum + d.mobileBytes);
    }
    return manualMobileBytes;
  }

  int get totalWifiBytes {
    if (PlatformInfo.supportsNativeTrafficMonitor && dailyUsage.isNotEmpty) {
      return dailyUsage.fold(0, (sum, d) => sum + d.wifiBytes);
    }
    return manualWifiBytes;
  }

  int get todayMobileBytes {
    if (PlatformInfo.supportsNativeTrafficMonitor && dailyUsage.isNotEmpty) {
      return dailyUsage.last.mobileBytes;
    }
    return manualMobileBytes;
  }

  int get todayWifiBytes {
    if (PlatformInfo.supportsNativeTrafficMonitor && dailyUsage.isNotEmpty) {
      return dailyUsage.last.wifiBytes;
    }
    return manualWifiBytes;
  }

  int get totalBytes => totalMobileBytes + totalWifiBytes;

  DataUsageState copyWith({
    bool? isLoading,
    bool? hasUsagePermission,
    List<DailyDataUsage>? dailyUsage,
    List<AppDataUsage>? appUsage,
    int? manualMobileBytes,
    int? manualWifiBytes,
  }) {
    return DataUsageState(
      isLoading: isLoading ?? this.isLoading,
      hasUsagePermission: hasUsagePermission ?? this.hasUsagePermission,
      dailyUsage: dailyUsage ?? this.dailyUsage,
      appUsage: appUsage ?? this.appUsage,
      manualMobileBytes: manualMobileBytes ?? this.manualMobileBytes,
      manualWifiBytes: manualWifiBytes ?? this.manualWifiBytes,
    );
  }
}

class DataUsageNotifier extends StateNotifier<DataUsageState> {
  DataUsageNotifier(this._repo) : super(const DataUsageState()) {
    refresh();
  }

  final TrafficRepository _repo;

  Future<void> refresh() async {
    state = state.copyWith(isLoading: true);
    if (PlatformInfo.supportsNativeTrafficMonitor) {
      final hasPerm = await _repo.hasUsageStatsPermission();
      if (hasPerm) {
        final daily = await _repo.getDailyDataUsage(days: 7);
        final apps = await _repo.getAppDataUsage(days: 7);
        state = state.copyWith(
          isLoading: false,
          hasUsagePermission: true,
          dailyUsage: daily,
          appUsage: apps,
        );
      } else {
        state = state.copyWith(
          isLoading: false,
          hasUsagePermission: false,
        );
      }
    } else {
      final manual = await _repo.getManualDataUsage();
      state = state.copyWith(
        isLoading: false,
        manualMobileBytes: manual.mobileBytes,
        manualWifiBytes: manual.wifiBytes,
      );
    }
  }

  Future<void> openUsagePermissionSettings() async {
    await _repo.openUsageStatsSettings();
  }

  Future<void> addManualUsage({
    int mobileBytes = 0,
    int wifiBytes = 0,
  }) async {
    await _repo.addManualDataUsage(
      mobileBytes: mobileBytes,
      wifiBytes: wifiBytes,
    );
    final updated = await _repo.getManualDataUsage();
    state = state.copyWith(
      manualMobileBytes: updated.mobileBytes,
      manualWifiBytes: updated.wifiBytes,
    );
  }

  Future<void> resetManualUsage() async {
    await _repo.resetManualDataUsage();
    state = state.copyWith(manualMobileBytes: 0, manualWifiBytes: 0);
  }
}

final dataUsageProvider =
    StateNotifierProvider<DataUsageNotifier, DataUsageState>((ref) {
  return DataUsageNotifier(ref.watch(trafficRepositoryProvider));
});
