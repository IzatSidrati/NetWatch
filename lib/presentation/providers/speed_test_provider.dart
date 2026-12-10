import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/constants/speed_test_endpoints.dart';
import '../../core/utils/platform_info.dart';
import '../../data/datasources/admob_service.dart';
import '../../domain/entities/speed_test_progress.dart';
import '../../domain/entities/speed_test_result.dart';
import '../../domain/repositories/speed_test_repository.dart';
import '../../domain/repositories/traffic_repository.dart';
import 'data_usage_provider.dart';
import 'settings_provider.dart';

class SpeedTestState {
  const SpeedTestState({
    required this.progress,
    required this.history,
  });

  final SpeedTestProgress progress;
  final List<SpeedTestResult> history;

  SpeedTestState copyWith({
    SpeedTestProgress? progress,
    List<SpeedTestResult>? history,
  }) {
    return SpeedTestState(
      progress: progress ?? this.progress,
      history: history ?? this.history,
    );
  }

  static const SpeedTestState initial = SpeedTestState(
    progress: SpeedTestProgress.initial,
    history: [],
  );
}

class SpeedTestNotifier extends StateNotifier<SpeedTestState> {
  SpeedTestNotifier(this._repo, this._trafficRepo, this._ref)
      : super(SpeedTestState.initial) {
    loadHistory();
  }

  final SpeedTestRepository _repo;
  final TrafficRepository _trafficRepo;
  final Ref _ref;
  StreamSubscription<SpeedTestProgress>? _sub;
  int _lastReportedBytes = 0;

  Future<void> loadHistory() async {
    final items = await _repo.getHistory();
    state = state.copyWith(history: items);
  }

  void startQuickTest() {
    if (state.progress.isRunning) return;
    _lastReportedBytes = 0;
    _sub?.cancel();

    _sub = _repo.runQuickSpeedTest().listen(
      (progress) async {
        final deltaBytes = progress.bytesTransferred > _lastReportedBytes
            ? progress.bytesTransferred - _lastReportedBytes
            : 0;
        _lastReportedBytes = progress.bytesTransferred;

        // Feed active speed test throughput into the live session monitor.
        if (progress.stage == SpeedTestStage.download) {
          _trafficRepo.recordSessionTraffic(
            downloadBytesPerSec: progress.currentSpeedBytesPerSec,
            uploadBytesPerSec: 0,
            deltaBytes: deltaBytes,
          );
        } else if (progress.stage == SpeedTestStage.upload) {
          _trafficRepo.recordSessionTraffic(
            downloadBytesPerSec: 0,
            uploadBytesPerSec: progress.currentSpeedBytesPerSec,
            deltaBytes: deltaBytes,
          );
        }

        state = state.copyWith(progress: progress);

        if (progress.stage == SpeedTestStage.completed) {
          final result = SpeedTestResult(
            id: DateTime.now().microsecondsSinceEpoch.toString(),
            timestamp: DateTime.now(),
            downloadBytesPerSec: progress.downloadBytesPerSec,
            uploadBytesPerSec: progress.uploadBytesPerSec,
            pingMs: progress.pingMs ?? 0,
            jitterMs: progress.jitterMs ?? 0,
            serverName: SpeedTestEndpoints.defaultServerLabel,
            networkType: PlatformInfo.platformLabel,
            totalBytesTransferred: progress.bytesTransferred,
          );
          await _repo.saveResult(result);
          await loadHistory();

          // On iOS & Web, also reflect test transfer bytes in manual/session tracker.
          if (!PlatformInfo.supportsNativeTrafficMonitor &&
              progress.bytesTransferred > 0) {
            await _ref
                .read(dataUsageProvider.notifier)
                .addManualUsage(wifiBytes: progress.bytesTransferred);
          }

          // Show Interstitial Ad on mobile (skipped for active Pro Pass & Web).
          final isPro = _ref.read(settingsProvider).isProActive;
          await AdMobService.instance
              .showInterstitialIfReady(isProUnlocked: isPro);
        }
      },
      onError: (Object error) {
        state = state.copyWith(
          progress: SpeedTestProgress(
            stage: SpeedTestStage.failed,
            overallProgress: 0,
            statusMessage: 'Speed test failed',
            errorMessage: error.toString(),
          ),
        );
      },
    );
  }

  void cancelTest() {
    _repo.cancelActiveTest();
    _sub?.cancel();
    state = state.copyWith(
      progress: const SpeedTestProgress(
        stage: SpeedTestStage.cancelled,
        overallProgress: 0,
        statusMessage: 'Speed test cancelled',
      ),
    );
  }

  Future<void> deleteResult(String id) async {
    await _repo.deleteResult(id);
    await loadHistory();
  }

  Future<void> clearHistory() async {
    await _repo.clearHistory();
    await loadHistory();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final speedTestProvider =
    StateNotifierProvider<SpeedTestNotifier, SpeedTestState>((ref) {
  return SpeedTestNotifier(
    ref.watch(speedTestRepositoryProvider),
    ref.watch(trafficRepositoryProvider),
    ref,
  );
});
