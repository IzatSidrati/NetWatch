import 'package:flutter/material.dart';

import '../../core/utils/speed_formatter.dart';
import '../../domain/entities/data_cap_config.dart';

/// Displays daily/monthly Data Cap progress and alert state.
class DataCapCard extends StatelessWidget {
  const DataCapCard({
    super.key,
    required this.config,
    required this.usedBytes,
    this.onConfigure,
  });

  final DataCapConfig config;
  final int usedBytes;
  final VoidCallback? onConfigure;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ratio = config.usageRatio(usedBytes).clamp(0.0, 1.0);
    final isExceeded = config.isLimitExceeded(usedBytes);
    final isWarning = config.isWarningReached(usedBytes);

    final statusColor = isExceeded
        ? theme.colorScheme.error
        : isWarning
            ? const Color(0xFFF59E0B)
            : theme.colorScheme.primary;

    final statusText = !config.enabled
        ? 'Alert disabled'
        : isExceeded
            ? 'Data cap exceeded!'
            : isWarning
                ? 'Approaching ${config.alertThresholdPercent}% warning threshold'
                : 'Within ${config.period.label.toLowerCase()} limit';

    return Card(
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
                      isExceeded
                          ? Icons.warning_amber_rounded
                          : Icons.notifications_active_outlined,
                      size: 20,
                      color: statusColor,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${config.period.label} Data Cap Alert',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (onConfigure != null)
                  TextButton(
                    onPressed: onConfigure,
                    child: const Text('Edit'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 10,
                backgroundColor:
                    theme.colorScheme.outlineVariant.withOpacity(0.25),
                color: statusColor,
              ),
            ),
            const SizedBox(height: 10),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${SpeedFormatter.formatBytes(usedBytes)} / '
                  '${SpeedFormatter.formatBytes(config.limitBytes)}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${(ratio * 100).toStringAsFixed(0)}%',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: statusColor,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              statusText,
              style: theme.textTheme.labelMedium?.copyWith(
                color: isExceeded || isWarning
                    ? statusColor
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
