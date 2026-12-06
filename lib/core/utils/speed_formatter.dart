import '../../domain/entities/speed_unit.dart';

/// Formatted representation of a network speed value and its unit.
class FormattedSpeed {
  const FormattedSpeed({
    required this.value,
    required this.unitLabel,
    required this.numericValue,
  });

  final String value;
  final String unitLabel;
  final double numericValue;

  String get fullText => '$value $unitLabel';
}

/// Utilities for formatting network speeds and data volumes consistently.
class SpeedFormatter {
  SpeedFormatter._();

  /// Converts bytes per second into a human-readable [FormattedSpeed]
  /// according to [unit] (`KB/s & MB/s` vs `Kbps & Mbps`).
  static FormattedSpeed formatSpeed(double bytesPerSecond, SpeedUnit unit) {
    final safeBytes = bytesPerSecond.isFinite && bytesPerSecond > 0
        ? bytesPerSecond
        : 0.0;

    if (unit == SpeedUnit.bytesPerSecond) {
      if (safeBytes >= 1024 * 1024) {
        final mbps = safeBytes / (1024 * 1024);
        return FormattedSpeed(
          value: mbps >= 100 ? mbps.toStringAsFixed(1) : mbps.toStringAsFixed(2),
          unitLabel: 'MB/s',
          numericValue: mbps,
        );
      } else {
        final kbps = safeBytes / 1024;
        return FormattedSpeed(
          value: kbps >= 100 ? kbps.toStringAsFixed(0) : kbps.toStringAsFixed(1),
          unitLabel: 'KB/s',
          numericValue: kbps,
        );
      }
    } else {
      final bitsPerSecond = safeBytes * 8;
      if (bitsPerSecond >= 1000 * 1000) {
        final mbps = bitsPerSecond / (1000 * 1000);
        return FormattedSpeed(
          value: mbps >= 100 ? mbps.toStringAsFixed(1) : mbps.toStringAsFixed(2),
          unitLabel: 'Mbps',
          numericValue: mbps,
        );
      } else {
        final kbps = bitsPerSecond / 1000;
        return FormattedSpeed(
          value: kbps >= 100 ? kbps.toStringAsFixed(0) : kbps.toStringAsFixed(1),
          unitLabel: 'Kbps',
          numericValue: kbps,
        );
      }
    }
  }

  /// Converts bytes per second into the chart's primary unit (MB/s or Mbps).
  static double toPrimaryUnitValue(double bytesPerSecond, SpeedUnit unit) {
    final safeBytes = bytesPerSecond.isFinite && bytesPerSecond > 0
        ? bytesPerSecond
        : 0.0;
    if (unit == SpeedUnit.bytesPerSecond) {
      return safeBytes / (1024 * 1024); // MB/s
    }
    return (safeBytes * 8) / (1000 * 1000); // Mbps
  }

  /// Formats a byte count (e.g. data usage) into B, KB, MB, or GB.
  static String formatBytes(int bytes) {
    if (bytes <= 0) return '0 B';
    const kb = 1024.0;
    const mb = kb * 1024;
    const gb = mb * 1024;

    if (bytes >= gb) {
      return '${(bytes / gb).toStringAsFixed(2)} GB';
    } else if (bytes >= mb) {
      return '${(bytes / mb).toStringAsFixed(1)} MB';
    } else if (bytes >= kb) {
      return '${(bytes / kb).toStringAsFixed(0)} KB';
    }
    return '$bytes B';
  }

  /// Formats milliseconds for ping / jitter.
  static String formatLatency(double? ms) {
    if (ms == null || !ms.isFinite || ms <= 0) return '--';
    return '${ms.round()} ms';
  }
}
