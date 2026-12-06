/// Persisted result of a completed Quick Speed Test.
class SpeedTestResult {
  const SpeedTestResult({
    required this.id,
    required this.timestamp,
    required this.downloadBytesPerSec,
    required this.uploadBytesPerSec,
    required this.pingMs,
    required this.jitterMs,
    required this.serverName,
    required this.networkType,
    required this.totalBytesTransferred,
  });

  final String id;
  final DateTime timestamp;
  final double downloadBytesPerSec;
  final double uploadBytesPerSec;
  final double pingMs;
  final double jitterMs;
  final String serverName;
  final String networkType;
  final int totalBytesTransferred;

  Map<String, dynamic> toJson() => {
        'id': id,
        'timestamp': timestamp.toIso8601String(),
        'downloadBytesPerSec': downloadBytesPerSec,
        'uploadBytesPerSec': uploadBytesPerSec,
        'pingMs': pingMs,
        'jitterMs': jitterMs,
        'serverName': serverName,
        'networkType': networkType,
        'totalBytesTransferred': totalBytesTransferred,
      };

  factory SpeedTestResult.fromJson(Map<String, dynamic> json) {
    return SpeedTestResult(
      id: json['id'] as String? ?? '',
      timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
          DateTime.now(),
      downloadBytesPerSec:
          (json['downloadBytesPerSec'] as num?)?.toDouble() ?? 0.0,
      uploadBytesPerSec:
          (json['uploadBytesPerSec'] as num?)?.toDouble() ?? 0.0,
      pingMs: (json['pingMs'] as num?)?.toDouble() ?? 0.0,
      jitterMs: (json['jitterMs'] as num?)?.toDouble() ?? 0.0,
      serverName: json['serverName'] as String? ?? 'Cloudflare Edge',
      networkType: json['networkType'] as String? ?? 'Network',
      totalBytesTransferred:
          (json['totalBytesTransferred'] as num?)?.toInt() ?? 0,
    );
  }
}
