import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../core/utils/speed_formatter.dart';
import '../../domain/entities/speed_test_result.dart';
import '../../domain/entities/speed_unit.dart';

/// Displays locally persisted Quick Speed Test results.
class SpeedTestHistoryList extends StatelessWidget {
  const SpeedTestHistoryList({
    super.key,
    required this.results,
    required this.speedUnit,
    required this.onDelete,
    required this.onClearAll,
  });

  final List<SpeedTestResult> results;
  final SpeedUnit speedUnit;
  final ValueChanged<String> onDelete;
  final VoidCallback onClearAll;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFmt = DateFormat('MMM d, HH:mm');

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
                      Icons.history_rounded,
                      size: 20,
                      color: theme.colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Speed Test History',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                if (results.isNotEmpty)
                  TextButton(
                    onPressed: onClearAll,
                    child: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (results.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Column(
                    children: [
                      Icon(
                        Icons.speed_rounded,
                        size: 36,
                        color: theme.colorScheme.onSurfaceVariant
                            .withOpacity(0.45),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No speed tests recorded yet',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Run a Quick Speed Test from the Dashboard to see history here.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: results.length,
                separatorBuilder: (_, __) => Divider(
                  height: 16,
                  color:
                      theme.colorScheme.outlineVariant.withOpacity(0.35),
                ),
                itemBuilder: (context, index) {
                  final item = results[index];
                  final down = SpeedFormatter.formatSpeed(
                    item.downloadBytesPerSec,
                    speedUnit,
                  );
                  final up = SpeedFormatter.formatSpeed(
                    item.uploadBytesPerSec,
                    speedUnit,
                  );

                  return Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              dateFmt.format(item.timestamp),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Ping ${SpeedFormatter.formatLatency(item.pingMs)} · '
                              'Jitter ${SpeedFormatter.formatLatency(item.jitterMs)}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            '↓ ${down.fullText}',
                            style: theme.textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                              color: theme.colorScheme.primary,
                            ),
                          ),
                          Text(
                            '↑ ${up.fullText}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.secondary,
                            ),
                          ),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 18),
                        tooltip: 'Delete result',
                        onPressed: () => onDelete(item.id),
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
