/// Display unit preference for network speed values.
enum SpeedUnit {
  /// Bytes per second: KB/s & MB/s.
  bytesPerSecond('KB/s & MB/s', 'MB/s', 'bytes'),

  /// Bits per second: Kbps & Mbps.
  bitsPerSecond('Kbps & Mbps', 'Mbps', 'bits');

  const SpeedUnit(this.displayName, this.primaryUnit, this.storageKey);

  final String displayName;
  final String primaryUnit;
  final String storageKey;

  static SpeedUnit fromStorageKey(String? key) {
    return SpeedUnit.values.firstWhere(
      (u) => u.storageKey == key,
      orElse: () => SpeedUnit.bitsPerSecond,
    );
  }
}
