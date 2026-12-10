import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/utils/platform_info.dart';
import '../../../core/utils/speed_formatter.dart';
import '../../../domain/entities/speed_test_progress.dart';
import '../../providers/data_usage_provider.dart';
import '../../providers/live_traffic_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/speed_test_provider.dart';
import '../../widgets/adaptive_container.dart';
import '../../widgets/data_usage_summary_card.dart';
import '../../widgets/debug_mobile_widget_preview.dart';
import '../../widgets/live_speed_chart.dart';
import '../../widgets/speed_gauge.dart';

/// Tab 1: Real-time Speed Dashboard & 1-Tap Quick Speed Test.
class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({
    super.key,
    required this.onNavigateToDataTab,
  });

  final VoidCallback onNavigateToDataTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final palette = ref.watch(activePaletteProvider);
    final liveTraffic = ref.watch(liveTrafficProvider);
    final speedTest = ref.watch(speedTestProvider);
    final dataUsage = ref.watch(dataUsageProvider);

    final progress = speedTest.progress;
    final isTesting = progress.isRunning;

    // Determine primary gauge reading: active test takes priority over live idle feed.
    final double gaugeBps;
    final String gaugeSubtitle;
    final Color gaugeAccent;

    if (isTesting) {
      gaugeBps = progress.currentSpeedBytesPerSec;
      gaugeSubtitle = switch (progress.stage) {
        SpeedTestStage.ping => 'Measuring Ping',
        SpeedTestStage.download => 'Downloading',
        SpeedTestStage.upload => 'Uploading',
        _ => 'Testing',
      };
      gaugeAccent = progress.stage == SpeedTestStage.upload
          ? palette.uploadAccent
          : palette.downloadAccent;
    } else if (progress.stage == SpeedTestStage.completed &&
        liveTraffic.latest.totalBytesPerSec == 0) {
      gaugeBps = progress.downloadBytesPerSec;
      gaugeSubtitle = 'Last Speed Test';
      gaugeAccent = palette.downloadAccent;
    } else {
      gaugeBps = liveTraffic.latest.downloadBytesPerSec > 0
          ? liveTraffic.latest.downloadBytesPerSec
          : liveTraffic.latest.uploadBytesPerSec;
      gaugeSubtitle = PlatformInfo.supportsNativeTrafficMonitor
          ? 'Live Traffic'
          : 'Active Session';
      gaugeAccent = palette.downloadAccent;
    }

    final displayDownloadBps = isTesting ||
            progress.stage == SpeedTestStage.completed
        ? progress.downloadBytesPerSec
        : liveTraffic.latest.downloadBytesPerSec;

    final displayUploadBps = isTesting ||
            progress.stage == SpeedTestStage.completed
        ? progress.uploadBytesPerSec
        : liveTraffic.latest.uploadBytesPerSec;

    final downFmt =
        SpeedFormatter.formatSpeed(displayDownloadBps, settings.speedUnit);
    final upFmt =
        SpeedFormatter.formatSpeed(displayUploadBps, settings.speedUnit);

    return AdaptiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
        children: [
          // Mode badge row
          Row(
            children: [
              _StatusChip(
                icon: PlatformInfo.supportsNativeTrafficMonitor
                    ? Icons.sensors_rounded
                    : Icons.bolt_rounded,
                label: PlatformInfo.supportsNativeTrafficMonitor
                    ? 'Android Native Monitor'
                    : '${PlatformInfo.platformLabel} Session Mode',
                color: palette.downloadAccent,
              ),
              const Spacer(),
              if (!settings.isProActive)
                _StatusChip(
                  icon: Icons.workspace_premium_outlined,
                  label: 'Free Plan',
                  color: theme.colorScheme.secondary,
                )
              else
                const _StatusChip(
                  icon: Icons.verified_rounded,
                  label: 'PRO 24h',
                  color: Color(0xFFF59E0B),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Main Gauge & Quick Speed Test Card
          Card(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 22),
              child: Column(
                children: [
                  SpeedGauge(
                    bytesPerSecond: gaugeBps,
                    speedUnit: settings.speedUnit,
                    accentColor: gaugeAccent,
                    subtitle: gaugeSubtitle,
                    progress: isTesting ? progress.overallProgress : null,
                    isActive: isTesting,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    progress.statusMessage,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: progress.stage == SpeedTestStage.failed
                          ? theme.colorScheme.error
                          : theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  if (progress.errorMessage != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      progress.errorMessage!,
                      textAlign: TextAlign.center,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),

                  // 3 Metric Tiles: Download, Upload, Ping/Jitter
                  Row(
                    children: [
                      Expanded(
                        child: _MetricTile(
                          icon: Icons.arrow_downward_rounded,
                          color: palette.downloadAccent,
                          label: 'Download',
                          value: downFmt.fullText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          icon: Icons.arrow_upward_rounded,
                          color: palette.uploadAccent,
                          label: 'Upload',
                          value: upFmt.fullText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _MetricTile(
                          icon: Icons.network_ping_rounded,
                          color: const Color(0xFFF59E0B),
                          label: 'Ping / Jitter',
                          value: progress.pingMs != null
                              ? '${progress.pingMs!.round()} / ${(progress.jitterMs ?? 0).round()} ms'
                              : '--',
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),

                  // 1-Tap Quick Speed Test Button
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        final notifier = ref.read(speedTestProvider.notifier);
                        if (isTesting) {
                          notifier.cancelTest();
                        } else {
                          notifier.startQuickTest();
                        }
                      },
                      style: isTesting
                          ? FilledButton.styleFrom(
                              backgroundColor: theme.colorScheme.errorContainer,
                              foregroundColor:
                                  theme.colorScheme.onErrorContainer,
                            )
                          : null,
                      icon: Icon(
                        isTesting
                            ? Icons.stop_rounded
                            : Icons.play_arrow_rounded,
                      ),
                      label: Text(
                        isTesting
                            ? 'Stop Speed Test (${(progress.overallProgress * 100).round()}%)'
                            : 'Quick Speed Test',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Real-Time Throughput Chart Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: LiveSpeedChart(
                samples: liveTraffic.history,
                speedUnit: settings.speedUnit,
                downloadColor: palette.downloadAccent,
                uploadColor: palette.uploadAccent,
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Mobile Data vs Wi-Fi Summary Card
          DataUsageSummaryCard(
            mobileBytes: dataUsage.totalMobileBytes,
            wifiBytes: dataUsage.totalWifiBytes,
            periodLabel: PlatformInfo.supportsNativeTrafficMonitor
                ? 'Last 7 Days'
                : 'Tracked Quota',
            onTapDetails: onNavigateToDataTab,
          ),
          if (kDebugMode) ...[
            const SizedBox(height: 16),
            const DebugMobileWidgetPreview(),
          ],
        ],
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  const _StatusChip({
    required this.icon,
    required this.label,
    required this.color,
  });

  final IconData icon;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withOpacity(0.14),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  const _MetricTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withOpacity(0.45),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
