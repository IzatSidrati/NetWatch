/// Aggregated Mobile and Wi-Fi data usage for a single calendar day.
class DailyDataUsage {
  const DailyDataUsage({
    required this.date,
    required this.mobileBytes,
    required this.wifiBytes,
  });

  final DateTime date;
  final int mobileBytes;
  final int wifiBytes;

  int get totalBytes => mobileBytes + wifiBytes;

  factory DailyDataUsage.fromMap(Map<dynamic, dynamic> map) {
    final epochMs = (map['timestamp'] as num?)?.toInt() ??
        DateTime.now().millisecondsSinceEpoch;
    return DailyDataUsage(
      date: DateTime.fromMillisecondsSinceEpoch(epochMs),
      mobileBytes: (map['mobileBytes'] as num?)?.toInt() ?? 0,
      wifiBytes: (map['wifiBytes'] as num?)?.toInt() ?? 0,
    );
  }
}
