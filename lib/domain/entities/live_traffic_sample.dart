/// Represents a single 1-second snapshot of real-time network traffic.
class LiveTrafficSample {
  const LiveTrafficSample({
    required this.timestamp,
    required this.downloadBytesPerSec,
    required this.uploadBytesPerSec,
    this.mobileSessionBytes = 0,
    this.wifiSessionBytes = 0,
    this.isNativeSource = false,
  });

  final DateTime timestamp;
  final double downloadBytesPerSec;
  final double uploadBytesPerSec;
  final int mobileSessionBytes;
  final int wifiSessionBytes;
  final bool isNativeSource;

  double get totalBytesPerSec => downloadBytesPerSec + uploadBytesPerSec;

  factory LiveTrafficSample.zero() => LiveTrafficSample(
        timestamp: DateTime.now(),
        downloadBytesPerSec: 0,
        uploadBytesPerSec: 0,
      );
}
