import 'package:flutter/material.dart';

import '../../core/utils/speed_formatter.dart';

/// Summary card comparing Mobile Data vs Wi-Fi usage with a proportional bar.
class DataUsageSummaryCard extends StatelessWidget {
  const DataUsageSummaryCard({
    super.key,
    required this.mobileBytes,
    required this.wifiBytes,
    required this.periodLabel,
    this.onTapDetails,
  });

  final int mobileBytes;
  final int wifiBytes;
  final String periodLabel;
  final VoidCallback? onTapDetails;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = mobileBytes + wifiBytes;
    final mobileRatio = total > 0 ? mobileBytes / total : 0.5;
    final wifiRatio = total > 0 ? wifiBytes / total : 0.5;

    const mobileColor = Color(0xFFF59E0B);
    final wifiColor = theme.colorScheme.primary;

    return Card(
      child: InkWell(
        onTap: onTapDetails,
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.data_usage_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Data Usage Summary',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      periodLabel,
                      style: theme.textTheme.labelSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _UsageColumn(
                      icon: Icons.signal_cellular_alt_rounded,
                      color: mobileColor,
                      label: 'Mobile Data',
                      value: SpeedFormatter.formatBytes(mobileBytes),
                    ),
                  ),
                  Container(
                    width: 1,
                    height: 40,
                    color: theme.colorScheme.outlineVariant
                        .withOpacity(0.4),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(left: 16),
                      child: _UsageColumn(
                        icon: Icons.wifi_rounded,
                        color: wifiColor,
                        label: 'Wi-Fi',
                        value: SpeedFormatter.formatBytes(wifiBytes),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: SizedBox(
                  height: 8,
                  child: Row(
                    children: [
                      Flexible(
                        flex: (mobileRatio * 1000).round().clamp(1, 1000),
                        child: Container(
                          color: total > 0
                              ? mobileColor
                              : theme.colorScheme.outlineVariant
                                  .withOpacity(0.3),
                        ),
                      ),
                      const SizedBox(width: 2),
                      Flexible(
                        flex: (wifiRatio * 1000).round().clamp(1, 1000),
                        child: Container(
                          color: total > 0
                              ? wifiColor
                              : theme.colorScheme.outlineVariant
                                  .withOpacity(0.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Total: ${SpeedFormatter.formatBytes(total)}',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (onTapDetails != null)
                    Text(
                      'View details →',
                      style: theme.textTheme.labelMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UsageColumn extends StatelessWidget {
  const _UsageColumn({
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}
