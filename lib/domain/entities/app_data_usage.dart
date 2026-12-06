/// Per-application data consumption (Android NetworkStatsManager).
class AppDataUsage {
  const AppDataUsage({
    required this.packageName,
    required this.appName,
    required this.mobileBytes,
    required this.wifiBytes,
    this.uid = 0,
  });

  final String packageName;
  final String appName;
  final int mobileBytes;
  final int wifiBytes;
  final int uid;

  int get totalBytes => mobileBytes + wifiBytes;

  factory AppDataUsage.fromMap(Map<dynamic, dynamic> map) {
    return AppDataUsage(
      packageName: map['packageName'] as String? ?? 'unknown',
      appName: map['appName'] as String? ?? 'Unknown App',
      mobileBytes: (map['mobileBytes'] as num?)?.toInt() ?? 0,
      wifiBytes: (map['wifiBytes'] as num?)?.toInt() ?? 0,
      uid: (map['uid'] as num?)?.toInt() ?? 0,
    );
  }
}
