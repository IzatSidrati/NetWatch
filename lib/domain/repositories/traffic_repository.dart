import '../entities/app_data_usage.dart';
import '../entities/daily_data_usage.dart';
import '../entities/live_traffic_sample.dart';
import '../entities/speed_unit.dart';

/// Repository contract for live traffic monitoring and data usage stats.
///
/// On Android, delegates to native Kotlin Foreground Service & NetworkStatsManager.
/// On iOS & Web, seamlessly falls back to active session tracking & manual tracker.
abstract class TrafficRepository {
  Stream<LiveTrafficSample> watchLiveTraffic();

  Future<bool> startBackgroundMonitor(SpeedUnit unit);
  Future<bool> stopBackgroundMonitor();
  Future<bool> isBackgroundMonitorRunning();
  Future<void> updateNativeSpeedUnit(SpeedUnit unit);

  Future<bool> hasUsageStatsPermission();
  Future<void> openUsageStatsSettings();
  Future<bool> hasNotificationPermission();
  Future<bool> requestNotificationPermission();

  Future<List<DailyDataUsage>> getDailyDataUsage({int days = 7});
  Future<List<AppDataUsage>> getAppDataUsage({int days = 7});

  /// Manual / session data usage tracking (primary mode on iOS & Web).
  Future<({int mobileBytes, int wifiBytes})> getManualDataUsage();
  Future<void> addManualDataUsage({int mobileBytes = 0, int wifiBytes = 0});
  Future<void> resetManualDataUsage();

  /// Feeds session bytes from active in-app speed tests into the live monitor.
  void recordSessionTraffic({
    required double downloadBytesPerSec,
    required double uploadBytesPerSec,
    int deltaBytes = 0,
  });
}
