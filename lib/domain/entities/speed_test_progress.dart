/// Current stage of an active Quick Speed Test.
enum SpeedTestStage {
  idle,
  ping,
  download,
  upload,
  completed,
  failed,
  cancelled,
}

/// Real-time progress emitted by [SpeedTestEngine] during a speed test.
class SpeedTestProgress {
  const SpeedTestProgress({
    required this.stage,
    required this.overallProgress,
    this.currentSpeedBytesPerSec = 0,
    this.downloadBytesPerSec = 0,
    this.uploadBytesPerSec = 0,
    this.pingMs,
    this.jitterMs,
    this.bytesTransferred = 0,
    this.statusMessage = '',
    this.errorMessage,
    this.downloadSamples = const [],
    this.uploadSamples = const [],
  });

  final SpeedTestStage stage;

  /// Overall progress in `[0.0, 1.0]`.
  final double overallProgress;

  /// Instantaneous speed for the active phase (bytes/sec).
  final double currentSpeedBytesPerSec;

  /// Latest measured download average (bytes/sec).
  final double downloadBytesPerSec;

  /// Latest measured upload average (bytes/sec).
  final double uploadBytesPerSec;

  final double? pingMs;
  final double? jitterMs;
  final int bytesTransferred;
  final String statusMessage;
  final String? errorMessage;

  /// Time-series samples (bytes/sec) collected during the download phase.
  final List<double> downloadSamples;

  /// Time-series samples (bytes/sec) collected during the upload phase.
  final List<double> uploadSamples;

  bool get isRunning =>
      stage == SpeedTestStage.ping ||
      stage == SpeedTestStage.download ||
      stage == SpeedTestStage.upload;

  SpeedTestProgress copyWith({
    SpeedTestStage? stage,
    double? overallProgress,
    double? currentSpeedBytesPerSec,
    double? downloadBytesPerSec,
    double? uploadBytesPerSec,
    double? pingMs,
    double? jitterMs,
    int? bytesTransferred,
    String? statusMessage,
    String? errorMessage,
    List<double>? downloadSamples,
    List<double>? uploadSamples,
  }) {
    return SpeedTestProgress(
      stage: stage ?? this.stage,
      overallProgress: overallProgress ?? this.overallProgress,
      currentSpeedBytesPerSec:
          currentSpeedBytesPerSec ?? this.currentSpeedBytesPerSec,
      downloadBytesPerSec: downloadBytesPerSec ?? this.downloadBytesPerSec,
      uploadBytesPerSec: uploadBytesPerSec ?? this.uploadBytesPerSec,
      pingMs: pingMs ?? this.pingMs,
      jitterMs: jitterMs ?? this.jitterMs,
      bytesTransferred: bytesTransferred ?? this.bytesTransferred,
      statusMessage: statusMessage ?? this.statusMessage,
      errorMessage: errorMessage ?? this.errorMessage,
      downloadSamples: downloadSamples ?? this.downloadSamples,
      uploadSamples: uploadSamples ?? this.uploadSamples,
    );
  }

  static const SpeedTestProgress initial = SpeedTestProgress(
    stage: SpeedTestStage.idle,
    overallProgress: 0,
    statusMessage: 'Ready to test your connection',
  );
}
