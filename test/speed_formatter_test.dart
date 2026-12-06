import 'package:flutter_test/flutter_test.dart';
import 'package:netwatch_speedmonitor/core/utils/speed_formatter.dart';
import 'package:netwatch_speedmonitor/domain/entities/data_cap_config.dart';
import 'package:netwatch_speedmonitor/domain/entities/speed_test_result.dart';
import 'package:netwatch_speedmonitor/domain/entities/speed_unit.dart';

void main() {
  group('SpeedFormatter', () {
    test('formats KB/s and MB/s accurately', () {
      final low = SpeedFormatter.formatSpeed(512 * 1024, SpeedUnit.bytesPerSecond);
      expect(low.unitLabel, 'KB/s');
      expect(low.value, '512');

      final high =
          SpeedFormatter.formatSpeed(12.5 * 1024 * 1024, SpeedUnit.bytesPerSecond);
      expect(high.unitLabel, 'MB/s');
      expect(high.value, '12.50');
    });

    test('formats Kbps and Mbps accurately', () {
      // 125,000 bytes/sec == 1,000,000 bits/sec == 1.00 Mbps
      final oneMbps = SpeedFormatter.formatSpeed(125000, SpeedUnit.bitsPerSecond);
      expect(oneMbps.unitLabel, 'Mbps');
      expect(oneMbps.value, '1.00');

      final lowKbps = SpeedFormatter.formatSpeed(62500, SpeedUnit.bitsPerSecond);
      expect(lowKbps.unitLabel, 'Kbps');
      expect(lowKbps.value, '500');
    });

    test('formats byte volumes cleanly', () {
      expect(SpeedFormatter.formatBytes(0), '0 B');
      expect(SpeedFormatter.formatBytes(512), '512 B');
      expect(SpeedFormatter.formatBytes(2048), '2 KB');
      expect(SpeedFormatter.formatBytes(5 * 1024 * 1024), '5.0 MB');
      expect(SpeedFormatter.formatBytes(2 * 1024 * 1024 * 1024), '2.00 GB');
    });
  });

  group('DataCapConfig', () {
    test('detects warning threshold and limit exceeded', () {
      const cap = DataCapConfig(
        enabled: true,
        period: DataCapPeriod.daily,
        limitMb: 1000,
        alertThresholdPercent: 80,
      );

      final at70Pct = (700 * 1024 * 1024).round();
      final at85Pct = (850 * 1024 * 1024).round();
      final at105Pct = (1050 * 1024 * 1024).round();

      expect(cap.isWarningReached(at70Pct), isFalse);
      expect(cap.isWarningReached(at85Pct), isTrue);
      expect(cap.isLimitExceeded(at85Pct), isFalse);
      expect(cap.isLimitExceeded(at105Pct), isTrue);
    });
  });

  group('SpeedTestResult', () {
    test('serializes and deserializes cleanly', () {
      final original = SpeedTestResult(
        id: 'test-1',
        timestamp: DateTime.utc(2026, 12, 6, 12, 0, 0),
        downloadBytesPerSec: 12500000,
        uploadBytesPerSec: 3125000,
        pingMs: 18.4,
        jitterMs: 2.1,
        serverName: 'Cloudflare Global Edge CDN',
        networkType: 'Android',
        totalBytesTransferred: 45000000,
      );

      final restored = SpeedTestResult.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.downloadBytesPerSec, original.downloadBytesPerSec);
      expect(restored.uploadBytesPerSec, original.uploadBytesPerSec);
      expect(restored.pingMs, original.pingMs);
      expect(restored.jitterMs, original.jitterMs);
    });
  });
}
