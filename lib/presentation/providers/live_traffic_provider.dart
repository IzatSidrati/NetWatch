import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/live_traffic_sample.dart';
import '../../domain/repositories/traffic_repository.dart';
import 'settings_provider.dart';

/// Rolling window of live traffic samples for the real-time dashboard chart.
class LiveTrafficState {
  const LiveTrafficState({
    required this.latest,
    required this.history,
  });

  final LiveTrafficSample latest;
  final List<LiveTrafficSample> history;

  static const int maxPoints = 30;

  factory LiveTrafficState.initial() => LiveTrafficState(
        latest: LiveTrafficSample.zero(),
        history: List.generate(maxPoints, (_) => LiveTrafficSample.zero()),
      );
}

class LiveTrafficNotifier extends StateNotifier<LiveTrafficState> {
  LiveTrafficNotifier(this._repo) : super(LiveTrafficState.initial()) {
    _sub = _repo.watchLiveTraffic().listen(_onSample);
  }

  final TrafficRepository _repo;
  StreamSubscription<LiveTrafficSample>? _sub;

  void _onSample(LiveTrafficSample sample) {
    final updated = [...state.history, sample];
    if (updated.length > LiveTrafficState.maxPoints) {
      updated.removeRange(0, updated.length - LiveTrafficState.maxPoints);
    }
    state = LiveTrafficState(latest: sample, history: updated);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}

final liveTrafficProvider =
    StateNotifierProvider<LiveTrafficNotifier, LiveTrafficState>((ref) {
  return LiveTrafficNotifier(ref.watch(trafficRepositoryProvider));
});
