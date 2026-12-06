import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../../core/utils/speed_formatter.dart';
import '../../domain/entities/live_traffic_sample.dart';
import '../../domain/entities/speed_unit.dart';

/// Smooth real-time line chart powered by `fl_chart` plotting Download and
/// Upload speeds over the latest 30 samples.
class LiveSpeedChart extends StatelessWidget {
  const LiveSpeedChart({
    super.key,
    required this.samples,
    required this.speedUnit,
    required this.downloadColor,
    required this.uploadColor,
  });

  final List<LiveTrafficSample> samples;
  final SpeedUnit speedUnit;
  final Color downloadColor;
  final Color uploadColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final downSpots = <FlSpot>[];
    final upSpots = <FlSpot>[];
    double maxY = 1.0;

    for (int i = 0; i < samples.length; i++) {
      final dVal = SpeedFormatter.toPrimaryUnitValue(
        samples[i].downloadBytesPerSec,
        speedUnit,
      );
      final uVal = SpeedFormatter.toPrimaryUnitValue(
        samples[i].uploadBytesPerSec,
        speedUnit,
      );
      downSpots.add(FlSpot(i.toDouble(), dVal));
      upSpots.add(FlSpot(i.toDouble(), uVal));
      maxY = math.max(maxY, math.max(dVal, uVal));
    }

    final chartMaxY = (maxY * 1.25).clamp(1.0, double.infinity);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Real-Time Throughput (${speedUnit.primaryUnit})',
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            Row(
              children: [
                _LegendDot(color: downloadColor, label: 'Down'),
                const SizedBox(width: 12),
                _LegendDot(color: uploadColor, label: 'Up'),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 130,
          child: LineChart(
            LineChartData(
              minY: 0,
              maxY: chartMaxY,
              gridData: FlGridData(
                show: true,
                drawVerticalLine: false,
                horizontalInterval: chartMaxY / 3,
                getDrawingHorizontalLine: (_) => FlLine(
                  color:
                      theme.colorScheme.outlineVariant.withOpacity(0.25),
                  strokeWidth: 1,
                ),
              ),
              titlesData: FlTitlesData(
                topTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                rightTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                bottomTitles: const AxisTitles(
                  sideTitles: SideTitles(showTitles: false),
                ),
                leftTitles: AxisTitles(
                  sideTitles: SideTitles(
                    showTitles: true,
                    reservedSize: 38,
                    interval: chartMaxY / 2,
                    getTitlesWidget: (value, _) => Text(
                      value >= 10
                          ? value.toStringAsFixed(0)
                          : value.toStringAsFixed(1),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ),
              ),
              borderData: FlBorderData(show: false),
              lineTouchData: const LineTouchData(enabled: false),
              lineBarsData: [
                LineChartBarData(
                  spots: downSpots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  color: downloadColor,
                  barWidth: 2.5,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        downloadColor.withOpacity(0.28),
                        downloadColor.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
                LineChartBarData(
                  spots: upSpots,
                  isCurved: true,
                  curveSmoothness: 0.3,
                  color: uploadColor,
                  barWidth: 2.0,
                  dotData: const FlDotData(show: false),
                  belowBarData: BarAreaData(
                    show: true,
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        uploadColor.withOpacity(0.16),
                        uploadColor.withOpacity(0.0),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            duration: const Duration(milliseconds: 220),
          ),
        ),
      ],
    );
  }
}

class _LegendDot extends StatelessWidget {
  const _LegendDot({required this.color, required this.label});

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
        const SizedBox(width: 5),
        Text(
          label,
          style: Theme.of(context).textTheme.labelSmall,
        ),
      ],
    );
  }
}
