import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/utils/speed_formatter.dart';
import '../../domain/entities/speed_unit.dart';
import '../providers/data_usage_provider.dart';
import '../providers/live_traffic_provider.dart';
import '../providers/settings_provider.dart';
import '../providers/speed_test_provider.dart';

/// Debug-only interactive preview showing how NetWatch appears as:
///  1. Android Status Bar live speed icon + ongoing Notification Card
///  2. iOS Home Screen Widget (WidgetKit style)
///
/// Guarded with [kDebugMode] so Flutter automatically strips it from
/// production (`--release`) builds.
class DebugMobileWidgetPreview extends ConsumerStatefulWidget {
  const DebugMobileWidgetPreview({super.key});

  @override
  ConsumerState<DebugMobileWidgetPreview> createState() =>
      _DebugMobileWidgetPreviewState();
}

class _DebugMobileWidgetPreviewState
    extends ConsumerState<DebugMobileWidgetPreview> {
  bool _simulateTraffic = true;
  Timer? _simTimer;
  double _simDownBps = 4.6 * 1024 * 1024; // ~36.8 Mbps
  double _simUpBps = 1.2 * 1024 * 1024; // ~9.6 Mbps
  final _rng = Random();

  @override
  void initState() {
    super.initState();
    _startSimTimer();
  }

  void _startSimTimer() {
    _simTimer?.cancel();
    _simTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!_simulateTraffic || !mounted) return;
      setState(() {
        // Gentle realistic fluctuation between ~1.5 MB/s and ~14 MB/s.
        final downDelta = (_rng.nextDouble() - 0.48) * 2.2 * 1024 * 1024;
        final upDelta = (_rng.nextDouble() - 0.5) * 0.6 * 1024 * 1024;
        _simDownBps =
            (_simDownBps + downDelta).clamp(450 * 1024, 15 * 1024 * 1024);
        _simUpBps = (_simUpBps + upDelta).clamp(120 * 1024, 5 * 1024 * 1024);
      });
    });
  }

  @override
  void dispose() {
    _simTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!kDebugMode) return const SizedBox.shrink();

    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final palette = ref.watch(activePaletteProvider);
    final liveTraffic = ref.watch(liveTrafficProvider);
    final speedTest = ref.watch(speedTestProvider);
    final dataUsage = ref.watch(dataUsageProvider);

    // Use real Speed Test / live speed if active, otherwise simulated values.
    final isRealActive = speedTest.progress.isRunning ||
        liveTraffic.latest.totalBytesPerSec > 0;

    final downBps = isRealActive
        ? (speedTest.progress.isRunning
            ? speedTest.progress.downloadBytesPerSec
            : liveTraffic.latest.downloadBytesPerSec)
        : (_simulateTraffic ? _simDownBps : 0.0);

    final upBps = isRealActive
        ? (speedTest.progress.isRunning
            ? speedTest.progress.uploadBytesPerSec
            : liveTraffic.latest.uploadBytesPerSec)
        : (_simulateTraffic ? _simUpBps : 0.0);

    final totalBps = downBps + upBps;
    final totalFmt = _formatCompactStatusBar(totalBps, settings.speedUnit);
    final downFmt = SpeedFormatter.formatSpeed(downBps, settings.speedUnit);
    final upFmt = SpeedFormatter.formatSpeed(upBps, settings.speedUnit);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B).withOpacity(0.18),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'DEBUG PREVIEW',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: Color(0xFFF59E0B),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Phone Status Bar & Widget',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Demo',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 4),
                    SizedBox(
                      height: 28,
                      child: Switch.adaptive(
                        value: _simulateTraffic,
                        onChanged: (v) => setState(() => _simulateTraffic = v),
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Auto-removed in production (--release) builds.',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 16),

            // 1. ANDROID STATUS BAR + NOTIFICATION PREVIEW
            Text(
              'Android Status Bar & Live Notification',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0A0D14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withOpacity(0.1)),
              ),
              padding: const EdgeInsets.all(12),
              child: Column(
                children: [
                  // Mock Android Status Bar
                  Row(
                    children: [
                      const Text(
                        '21:05',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(width: 10),
                      // Live Bitmap Icon (mirrors NetSpeedService.kt)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              totalFmt.value,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                height: 1.0,
                              ),
                            ),
                            Text(
                              totalFmt.unit,
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 7,
                                fontWeight: FontWeight.w700,
                                height: 1.0,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Spacer(),
                      const Icon(Icons.wifi_rounded,
                          color: Colors.white, size: 14),
                      const SizedBox(width: 5),
                      const Icon(Icons.signal_cellular_alt_rounded,
                          color: Colors.white, size: 14),
                      const SizedBox(width: 5),
                      const Icon(Icons.battery_5_bar_rounded,
                          color: Colors.white, size: 15),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Mock Android Foreground Notification Card
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A2234),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(9),
                          child: Image.asset(
                            'assets/images/app_logo.png',
                            width: 34,
                            height: 34,
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NetWatch · ${totalFmt.value} ${totalFmt.unit}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '↓ ${downFmt.fullText}   ↑ ${upFmt.fullText}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.75),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'now',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.45),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. HOME SCREEN WIDGET PREVIEW — CONCEPT D (Split Quota & Speed 4x2)
            Text(
              'Home Screen Widget (Android & iOS) — Split Quota & Speed (4×2)',
              style: theme.textTheme.labelMedium?.copyWith(
                fontWeight: FontWeight.w700,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 8),
            _SplitQuotaSpeedWidget(
              downloadText: downFmt.fullText,
              uploadText: upFmt.fullText,
              downloadColor: palette.downloadAccent,
              uploadColor: palette.uploadAccent,
              seedColor: palette.seedColor,
              usedBytes: dataUsage.totalBytes > 0
                  ? dataUsage.totalBytes
                  : (_simulateTraffic ? (6.4 * 1024 * 1024 * 1024).round() : 0),
              limitBytes: settings.dataCap.limitBytes,
              networkLabel: 'Wi-Fi',
            ),
          ],
        ),
      ),
    );
  }

  ({String value, String unit}) _formatCompactStatusBar(
    double bytesPerSec,
    SpeedUnit unit,
  ) {
    final fmt = SpeedFormatter.formatSpeed(bytesPerSec, unit);
    final compact = fmt.numericValue >= 10
        ? fmt.numericValue.toStringAsFixed(0)
        : fmt.numericValue.toStringAsFixed(1);
    return (value: compact, unit: fmt.unitLabel);
  }
}

/// Concept D: Split Quota & Speed (4x2) Home Screen Widget layout.
/// Left: real-time Download & Upload telemetry.
/// Right: circular Data Cap ring with used/limit readout.
class _SplitQuotaSpeedWidget extends StatelessWidget {
  const _SplitQuotaSpeedWidget({
    required this.downloadText,
    required this.uploadText,
    required this.downloadColor,
    required this.uploadColor,
    required this.seedColor,
    required this.usedBytes,
    required this.limitBytes,
    required this.networkLabel,
  });

  final String downloadText;
  final String uploadText;
  final Color downloadColor;
  final Color uploadColor;
  final Color seedColor;
  final int usedBytes;
  final int limitBytes;
  final String networkLabel;

  @override
  Widget build(BuildContext context) {
    final ratio = limitBytes > 0 ? (usedBytes / limitBytes).clamp(0.0, 1.0) : 0.0;
    final pct = (ratio * 100).round();
    final ringColor = ratio >= 0.9
        ? const Color(0xFFEF4444)
        : ratio >= 0.75
            ? const Color(0xFFF59E0B)
            : uploadColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          colors: [
            const Color(0xFF0E172A),
            Color.lerp(const Color(0xFF15243D), seedColor, 0.22)!,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: uploadColor.withOpacity(0.28)),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            // Left Column (7/12): Live Speed
            Expanded(
              flex: 7,
              child: Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(5),
                              child: Image.asset(
                                'assets/images/app_logo.png',
                                width: 18,
                                height: 18,
                                fit: BoxFit.cover,
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'NetWatch',
                              style: TextStyle(
                                color: uploadColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: uploadColor.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            networkLabel,
                            style: TextStyle(
                              color: uploadColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'Download',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      downloadText,
                      style: TextStyle(
                        color: downloadColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        height: 1.15,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Upload',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 11,
                      ),
                    ),
                    Text(
                      uploadText,
                      style: TextStyle(
                        color: uploadColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            // Subtle Vertical Divider
            Container(
              width: 1,
              color: Colors.white.withOpacity(0.12),
            ),

            // Right Column (5/12): Circular Data Cap Ring
            Expanded(
              flex: 5,
              child: Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(
                      width: 78,
                      height: 78,
                      child: CustomPaint(
                        painter: _DataCapRingPainter(
                          ratio: ratio,
                          ringColor: ringColor,
                          trackColor: Colors.white.withOpacity(0.12),
                        ),
                        child: Center(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '$pct%',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                  height: 1.0,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Cap',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.55),
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${SpeedFormatter.formatBytes(usedBytes)} / '
                        '${SpeedFormatter.formatBytes(limitBytes)}',
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.82),
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DataCapRingPainter extends CustomPainter {
  _DataCapRingPainter({
    required this.ratio,
    required this.ringColor,
    required this.trackColor,
  });

  final double ratio;
  final Color ringColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (min(size.width, size.height) / 2) - 5;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 7;

    canvas.drawCircle(center, radius, trackPaint);

    if (ratio > 0) {
      final activePaint = Paint()
        ..color = ringColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 7
        ..strokeCap = StrokeCap.round;

      final rect = Rect.fromCircle(center: center, radius: radius);
      canvas.drawArc(
        rect,
        -pi / 2,
        2 * pi * ratio,
        false,
        activePaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DataCapRingPainter oldDelegate) {
    return oldDelegate.ratio != ratio || oldDelegate.ringColor != ringColor;
  }
}
