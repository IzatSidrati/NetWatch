import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../core/utils/platform_info.dart';
import '../../../core/utils/speed_formatter.dart';
import '../../../domain/entities/app_data_usage.dart';
import '../../../domain/entities/daily_data_usage.dart';
import '../../providers/data_usage_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/speed_test_provider.dart';
import '../../widgets/ad_native_card_widget.dart';
import '../../widgets/adaptive_container.dart';
import '../../widgets/data_cap_card.dart';
import '../../widgets/data_usage_summary_card.dart';
import '../../widgets/speed_test_history_list.dart';

/// Tab 2: Adaptive Data & Apps screen.
///
/// - On Android: Displays 7-day Mobile vs Wi-Fi bar chart + top installed apps
///   by data consumption (via MethodChannel -> NetworkStatsManager).
/// - On iOS & Web: Displays manual/session quota tracker, Data Cap Alert, and
///   persisted Quick Speed Test history.
class DataAppsScreen extends ConsumerWidget {
  const DataAppsScreen({
    super.key,
    required this.onNavigateToSettings,
  });

  final VoidCallback onNavigateToSettings;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataState = ref.watch(dataUsageProvider);
    final settings = ref.watch(settingsProvider);
    final speedTest = ref.watch(speedTestProvider);
    final isAndroid = PlatformInfo.supportsNativeTrafficMonitor;

    return AdaptiveContainer(
      child: RefreshIndicator(
        onRefresh: () => ref.read(dataUsageProvider.notifier).refresh(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            if (isAndroid) ...[
              if (!dataState.hasUsagePermission) ...[
                _UsagePermissionBanner(
                  onGrant: () async {
                    await ref
                        .read(dataUsageProvider.notifier)
                        .openUsagePermissionSettings();
                  },
                  onRefresh: () =>
                      ref.read(dataUsageProvider.notifier).refresh(),
                ),
                const SizedBox(height: 16),
              ],
              _AndroidSevenDayChartCard(dailyUsage: dataState.dailyUsage),
              const SizedBox(height: 16),
              _AndroidAppUsageCard(
                apps: dataState.appUsage,
                isLoading: dataState.isLoading,
              ),
              const SizedBox(height: 16),
            ] else ...[
              DataUsageSummaryCard(
                mobileBytes: dataState.manualMobileBytes,
                wifiBytes: dataState.manualWifiBytes,
                periodLabel: '${PlatformInfo.platformLabel} Tracker',
              ),
              const SizedBox(height: 12),
              _ManualTrackerActionsCard(
                onAddUsage: () => _showAddUsageDialog(context, ref),
                onReset: () =>
                    ref.read(dataUsageProvider.notifier).resetManualUsage(),
              ),
              const SizedBox(height: 16),
            ],

            // Data Cap Alert (shown across all platforms)
            DataCapCard(
              config: settings.dataCap,
              usedBytes: dataState.totalBytes,
              onConfigure: onNavigateToSettings,
            ),
            const SizedBox(height: 16),

            // Native Ad Card (Android & iOS only, hidden for Pro users)
            const AdNativeCardWidget(),
            const SizedBox(height: 16),

            // Speed Test History (primary on iOS & Web, also accessible on Android)
            SpeedTestHistoryList(
              results: speedTest.history,
              speedUnit: settings.speedUnit,
              onDelete: (id) =>
                  ref.read(speedTestProvider.notifier).deleteResult(id),
              onClearAll: () =>
                  ref.read(speedTestProvider.notifier).clearHistory(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddUsageDialog(BuildContext context, WidgetRef ref) async {
    final controller = TextEditingController();
    bool isMobile = true;

    await showDialog<void>(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setState) {
            return AlertDialog(
              title: const Text('Log Data Usage'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<bool>(
                    segments: const [
                      ButtonSegment(
                        value: true,
                        label: Text('Mobile'),
                        icon: Icon(Icons.signal_cellular_alt_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: false,
                        label: Text('Wi-Fi'),
                        icon: Icon(Icons.wifi_rounded, size: 16),
                      ),
                    ],
                    selected: {isMobile},
                    onSelectionChanged: (s) =>
                        setState(() => isMobile = s.first),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: controller,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Amount (MB)',
                      hintText: 'e.g. 250',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton(
                  onPressed: () {
                    final mb = double.tryParse(controller.text.trim()) ?? 0;
                    if (mb > 0) {
                      final bytes = (mb * 1024 * 1024).round();
                      ref.read(dataUsageProvider.notifier).addManualUsage(
                            mobileBytes: isMobile ? bytes : 0,
                            wifiBytes: isMobile ? 0 : bytes,
                          );
                    }
                    Navigator.of(ctx).pop();
                  },
                  child: const Text('Add'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}

class _ManualTrackerActionsCard extends StatelessWidget {
  const _ManualTrackerActionsCard({
    required this.onAddUsage,
    required this.onReset,
  });

  final VoidCallback onAddUsage;
  final VoidCallback onReset;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Expanded(
              child: Text(
                'Speed tests automatically log here. Add manual carrier usage anytime.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(width: 12),
            OutlinedButton.icon(
              onPressed: onAddUsage,
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Log MB'),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: onReset,
              tooltip: 'Reset tracked usage',
              icon: const Icon(Icons.restart_alt_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _UsagePermissionBanner extends StatelessWidget {
  const _UsagePermissionBanner({
    required this.onGrant,
    required this.onRefresh,
  });

  final VoidCallback onGrant;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      color: theme.colorScheme.primaryContainer.withOpacity(0.45),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.lock_open_rounded,
                    color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Usage Access Required',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Grant Android Usage Access so NetWatch can display your 7-day '
              'data breakdown and per-app network usage.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                FilledButton(
                  onPressed: onGrant,
                  child: const Text('Grant Access'),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: onRefresh,
                  child: const Text('I\'ve enabled it'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _AndroidSevenDayChartCard extends StatelessWidget {
  const _AndroidSevenDayChartCard({required this.dailyUsage});

  final List<DailyDataUsage> dailyUsage;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const mobileColor = Color(0xFFF59E0B);
    final wifiColor = theme.colorScheme.primary;
    final dayFmt = DateFormat('E');

    final items = dailyUsage.isNotEmpty
        ? dailyUsage
        : List.generate(
            7,
            (i) => DailyDataUsage(
              date: DateTime.now().subtract(Duration(days: 6 - i)),
              mobileBytes: 0,
              wifiBytes: 0,
            ),
          );

    double maxMb = 10;
    for (final d in items) {
      final totalMb = d.totalBytes / (1024 * 1024);
      maxMb = math.max(maxMb, totalMb);
    }
    final maxY = maxMb * 1.25;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '7-Day Data Usage (MB)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Row(
                  children: [
                    const _MiniLegend(color: mobileColor, label: 'Mobile'),
                    const SizedBox(width: 10),
                    _MiniLegend(color: wifiColor, label: 'Wi-Fi'),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 170,
              child: BarChart(
                BarChartData(
                  maxY: maxY,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: theme.colorScheme.outlineVariant
                          .withOpacity(0.25),
                      strokeWidth: 1,
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (val, _) => Text(
                          val.toStringAsFixed(0),
                          style: theme.textTheme.labelSmall,
                        ),
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (val, _) {
                          final idx = val.toInt();
                          if (idx < 0 || idx >= items.length) {
                            return const SizedBox.shrink();
                          }
                          return Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              dayFmt.format(items[idx].date),
                              style: theme.textTheme.labelSmall,
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  barGroups: List.generate(items.length, (i) {
                    final mobileMb = items[i].mobileBytes / (1024 * 1024);
                    final wifiMb = items[i].wifiBytes / (1024 * 1024);
                    return BarChartGroupData(
                      x: i,
                      barsSpace: 4,
                      barRods: [
                        BarChartRodData(
                          toY: mobileMb,
                          width: 8,
                          color: mobileColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                        BarChartRodData(
                          toY: wifiMb,
                          width: 8,
                          color: wifiColor,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(4),
                          ),
                        ),
                      ],
                    );
                  }),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AndroidAppUsageCard extends StatelessWidget {
  const _AndroidAppUsageCard({
    required this.apps,
    required this.isLoading,
  });

  final List<AppDataUsage> apps;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final maxBytes = apps.isNotEmpty ? math.max(apps.first.totalBytes, 1) : 1;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.apps_rounded,
                    size: 20, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  'Top Data-Using Apps (7 Days)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (isLoading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (apps.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 16),
                child: Text(
                  'No per-app network stats available yet. Grant Usage Access and pull to refresh.',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: math.min(apps.length, 15),
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder: (context, index) {
                  final app = apps[index];
                  final ratio = (app.totalBytes / maxBytes).clamp(0.02, 1.0);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 16,
                            backgroundColor:
                                theme.colorScheme.primaryContainer,
                            child: Text(
                              app.appName.isNotEmpty
                                  ? app.appName[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  app.appName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'Mobile ${SpeedFormatter.formatBytes(app.mobileBytes)} · '
                                  'Wi-Fi ${SpeedFormatter.formatBytes(app.wifiBytes)}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            SpeedFormatter.formatBytes(app.totalBytes),
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: ratio,
                          minHeight: 5,
                          backgroundColor: theme.colorScheme.outlineVariant
                              .withOpacity(0.2),
                        ),
                      ),
                    ],
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _MiniLegend extends StatelessWidget {
  const _MiniLegend({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        Text(label, style: Theme.of(context).textTheme.labelSmall),
      ],
    );
  }
}
