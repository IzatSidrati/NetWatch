import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/utils/platform_info.dart';
import '../../domain/entities/app_data_usage.dart';
import '../../domain/entities/daily_data_usage.dart';
import '../../domain/entities/live_traffic_sample.dart';
import '../../domain/entities/speed_unit.dart';

/// Platform-safe bridge to Android's native `NetSpeedService` and
/// `NetworkStatsManager` over `MethodChannel: com.netwatch.speedmonitor/traffic`.
///
/// On iOS and Web, every method safely no-ops or returns empty/false defaults
/// so the app never throws [MissingPluginException].
class AndroidTrafficBridge {
  AndroidTrafficBridge();

  static const MethodChannel _methodChannel =
      MethodChannel(AppConstants.trafficMethodChannel);
  static const EventChannel _eventChannel =
      EventChannel(AppConstants.trafficEventChannel);

  bool get isSupported => PlatformInfo.supportsNativeTrafficMonitor;

  /// Stream of 1-second traffic updates emitted from Android's `TrafficStats`.
  Stream<LiveTrafficSample> nativeTrafficStream() {
    if (!isSupported) return const Stream.empty();
    return _eventChannel.receiveBroadcastStream().map((event) {
      if (event is Map) {
        final rxBps = (event['downloadBytesPerSec'] as num?)?.toDouble() ?? 0.0;
        final txBps = (event['uploadBytesPerSec'] as num?)?.toDouble() ?? 0.0;
        final mobileBytes = (event['mobileBytes'] as num?)?.toInt() ?? 0;
        final wifiBytes = (event['wifiBytes'] as num?)?.toInt() ?? 0;
        return LiveTrafficSample(
          timestamp: DateTime.now(),
          downloadBytesPerSec: rxBps,
          uploadBytesPerSec: txBps,
          mobileSessionBytes: mobileBytes,
          wifiSessionBytes: wifiBytes,
          isNativeSource: true,
        );
      }
      return LiveTrafficSample.zero();
    });
  }

  Future<bool> startService(SpeedUnit unit) async {
    if (!isSupported) return false;
    try {
      final result = await _methodChannel.invokeMethod<bool>(
        'startService',
        {'unit': unit.storageKey},
      );
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> stopService() async {
    if (!isSupported) return false;
    try {
      final result = await _methodChannel.invokeMethod<bool>('stopService');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<bool> isServiceRunning() async {
    if (!isSupported) return false;
    try {
      final result =
          await _methodChannel.invokeMethod<bool>('isServiceRunning');
      return result ?? false;
    } on PlatformException {
      return false;
    } on MissingPluginException {
      return false;
    }
  }

  Future<void> setSpeedUnit(SpeedUnit unit) async {
    if (!isSupported) return;
    try {
      await _methodChannel.invokeMethod<void>(
        'setSpeedUnit',
        {'unit': unit.storageKey},
      );
    } catch (_) {
      // Ignore if service is not running.
    }
  }

  Future<bool> hasUsageStatsPermission() async {
    if (!isSupported) return false;
    try {
      final result =
          await _methodChannel.invokeMethod<bool>('hasUsageStatsPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openUsageStatsSettings() async {
    if (!isSupported) return;
    try {
      await _methodChannel.invokeMethod<void>('openUsageStatsSettings');
    } catch (_) {
      // Ignore platform errors.
    }
  }

  Future<bool> hasNotificationPermission() async {
    if (!isSupported) return true;
    try {
      final result =
          await _methodChannel.invokeMethod<bool>('hasNotificationPermission');
      return result ?? true;
    } catch (_) {
      return true;
    }
  }

  Future<bool> requestNotificationPermission() async {
    if (!isSupported) return true;
    try {
      final result = await _methodChannel
          .invokeMethod<bool>('requestNotificationPermission');
      return result ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<List<DailyDataUsage>> getDailyDataUsage({int days = 7}) async {
    if (!isSupported) return const [];
    try {
      final rawList = await _methodChannel.invokeMethod<List<dynamic>>(
        'getDailyDataUsage',
        {'days': days},
      );
      if (rawList == null) return const [];
      return rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(DailyDataUsage.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<List<AppDataUsage>> getAppDataUsage({int days = 7}) async {
    if (!isSupported) return const [];
    try {
      final rawList = await _methodChannel.invokeMethod<List<dynamic>>(
        'getAppDataUsage',
        {'days': days},
      );
      if (rawList == null) return const [];
      return rawList
          .whereType<Map<dynamic, dynamic>>()
          .map(AppDataUsage.fromMap)
          .toList();
    } catch (_) {
      return const [];
    }
  }
}
