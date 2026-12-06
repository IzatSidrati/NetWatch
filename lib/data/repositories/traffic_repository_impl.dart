import 'dart:async';

import '../../domain/entities/app_data_usage.dart';
import '../../domain/entities/daily_data_usage.dart';
import '../../domain/entities/live_traffic_sample.dart';
import '../../domain/entities/speed_unit.dart';
import '../../domain/repositories/traffic_repository.dart';
import '../datasources/android_traffic_bridge.dart';
import '../datasources/local_storage_datasource.dart';

/// Adaptive implementation of [TrafficRepository].
///
/// - On Android: streams real-time TrafficStats from native Kotlin and queries
///   7-day & per-app consumption via NetworkStatsManager.
/// - On iOS & Web: automatically operates in Active Session Monitor mode,
///   streaming live in-app session speed and persisting manual/session quota.
class TrafficRepositoryImpl implements TrafficRepository {
  TrafficRepositoryImpl(this._bridge, this._storage);

  final AndroidTrafficBridge _bridge;
  final LocalStorageDataSource _storage;

  final StreamController<LiveTrafficSample> _sessionController =
      StreamController<LiveTrafficSample>.broadcast();

  double _latestSessionDown = 0;
  double _latestSessionUp = 0;
  int _sessionWifiBytes = 0;
  DateTime _lastSessionTick = DateTime.fromMillisecondsSinceEpoch(0);

  @override
  Stream<LiveTrafficSample> watchLiveTraffic() {
    if (_bridge.isSupported) {
      // Combine native Android stream with graceful fallback if the stream fails.
      return _bridge.nativeTrafficStream().handleError((_) {});
    }

    // iOS & Web Active Session Monitor: emits 1-second heartbeats so the live
    // chart stays responsive and reflects active SpeedTestEngine throughput.
    late StreamController<LiveTrafficSample> controller;
    Timer? timer;
    StreamSubscription<LiveTrafficSample>? sub;

    controller = StreamController<LiveTrafficSample>(
      onListen: () {
        sub = _sessionController.stream.listen(controller.add);
        timer = Timer.periodic(const Duration(seconds: 1), (_) {
          final idleDuration = DateTime.now().difference(_lastSessionTick);
          final decay = idleDuration.inSeconds >= 2 ? 0.0 : 1.0;
          controller.add(
            LiveTrafficSample(
              timestamp: DateTime.now(),
              downloadBytesPerSec: _latestSessionDown * decay,
              uploadBytesPerSec: _latestSessionUp * decay,
              wifiSessionBytes: _sessionWifiBytes,
              isNativeSource: false,
            ),
          );
        });
      },
      onCancel: () {
        timer?.cancel();
        sub?.cancel();
      },
    );

    return controller.stream;
  }

  @override
  void recordSessionTraffic({
    required double downloadBytesPerSec,
    required double uploadBytesPerSec,
    int deltaBytes = 0,
  }) {
    _latestSessionDown = downloadBytesPerSec;
    _latestSessionUp = uploadBytesPerSec;
    _sessionWifiBytes += deltaBytes;
    _lastSessionTick = DateTime.now();

    if (!_bridge.isSupported && !_sessionController.isClosed) {
      _sessionController.add(
        LiveTrafficSample(
          timestamp: DateTime.now(),
          downloadBytesPerSec: downloadBytesPerSec,
          uploadBytesPerSec: uploadBytesPerSec,
          wifiSessionBytes: _sessionWifiBytes,
          isNativeSource: false,
        ),
      );
    }
  }

  @override
  Future<bool> startBackgroundMonitor(SpeedUnit unit) =>
      _bridge.startService(unit);

  @override
  Future<bool> stopBackgroundMonitor() => _bridge.stopService();

  @override
  Future<bool> isBackgroundMonitorRunning() => _bridge.isServiceRunning();

  @override
  Future<void> updateNativeSpeedUnit(SpeedUnit unit) =>
      _bridge.setSpeedUnit(unit);

  @override
  Future<bool> hasUsageStatsPermission() => _bridge.hasUsageStatsPermission();

  @override
  Future<void> openUsageStatsSettings() => _bridge.openUsageStatsSettings();

  @override
  Future<bool> hasNotificationPermission() =>
      _bridge.hasNotificationPermission();

  @override
  Future<bool> requestNotificationPermission() =>
      _bridge.requestNotificationPermission();

  @override
  Future<List<DailyDataUsage>> getDailyDataUsage({int days = 7}) =>
      _bridge.getDailyDataUsage(days: days);

  @override
  Future<List<AppDataUsage>> getAppDataUsage({int days = 7}) =>
      _bridge.getAppDataUsage(days: days);

  @override
  Future<({int mobileBytes, int wifiBytes})> getManualDataUsage() =>
      _storage.loadManualDataUsage();

  @override
  Future<void> addManualDataUsage({
    int mobileBytes = 0,
    int wifiBytes = 0,
  }) async {
    final current = await _storage.loadManualDataUsage();
    await _storage.saveManualDataUsage(
      mobileBytes: current.mobileBytes + mobileBytes,
      wifiBytes: current.wifiBytes + wifiBytes,
    );
  }

  @override
  Future<void> resetManualDataUsage() =>
      _storage.saveManualDataUsage(mobileBytes: 0, wifiBytes: 0);
}
