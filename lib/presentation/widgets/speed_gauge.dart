import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/utils/speed_formatter.dart';
import '../../domain/entities/speed_unit.dart';

/// Custom-painted animated radial speedometer gauge for real-time speed
/// monitoring and Quick Speed Test visualization.
class SpeedGauge extends StatelessWidget {
  const SpeedGauge({
    super.key,
    required this.bytesPerSecond,
    required this.speedUnit,
    required this.accentColor,
    required this.subtitle,
    this.progress,
    this.isActive = false,
  });

  final double bytesPerSecond;
  final SpeedUnit speedUnit;
  final Color accentColor;
  final String subtitle;

  /// Optional test progress `[0.0, 1.0]`. When null, gauge scales by speed.
  final double? progress;
  final bool isActive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final formatted = SpeedFormatter.formatSpeed(bytesPerSecond, speedUnit);

    // Non-linear logarithmic scale so both 500 KB/s and 100 MB/s read cleanly.
    final primaryVal =
        SpeedFormatter.toPrimaryUnitValue(bytesPerSecond, speedUnit);
    final maxScale = speedUnit == SpeedUnit.bitsPerSecond ? 200.0 : 25.0;
    final normalizedSpeed = primaryVal <= 0
        ? 0.0
        : (math.log(1 + primaryVal) / math.log(1 + maxScale)).clamp(0.0, 1.0);

    final sweepFraction = normalizedSpeed;

    return SizedBox(
      height: 220,
      width: 220,
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(end: sweepFraction),
        duration: const Duration(milliseconds: 350),
        curve: Curves.easeOutCubic,
        builder: (context, animatedValue, _) {
          return CustomPaint(
            painter: _SpeedGaugePainter(
              fraction: animatedValue,
              trackColor:
                  theme.colorScheme.outlineVariant.withOpacity(0.25),
              activeColor: accentColor,
              secondaryColor: theme.colorScheme.secondary,
              outerProgress: progress,
            ),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (isActive)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 3,
                      ),
                      margin: const EdgeInsets.only(bottom: 6),
                      decoration: BoxDecoration(
                        color: accentColor.withOpacity(0.16),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        subtitle.toUpperCase(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.8,
                          color: accentColor,
                        ),
                      ),
                    )
                  else
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        subtitle,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  Text(
                    formatted.value,
                    style: theme.textTheme.displaySmall?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -1.2,
                      height: 1.05,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formatted.unitLabel,
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: accentColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SpeedGaugePainter extends CustomPainter {
  _SpeedGaugePainter({
    required this.fraction,
    required this.trackColor,
    required this.activeColor,
    required this.secondaryColor,
    this.outerProgress,
  });

  final double fraction;
  final Color trackColor;
  final Color activeColor;
  final Color secondaryColor;
  final double? outerProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - 16;

    const startAngle = 135 * math.pi / 180;
    const totalSweep = 270 * math.pi / 180;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 14
      ..strokeCap = StrokeCap.round;

    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, totalSweep, false, trackPaint);

    if (fraction > 0.005) {
      final activeSweep = totalSweep * fraction;
      final gradient = SweepGradient(
        startAngle: startAngle,
        endAngle: startAngle + totalSweep,
        colors: [activeColor, secondaryColor, activeColor],
        transform: const GradientRotation(startAngle),
      );

      final activePaint = Paint()
        ..shader = gradient.createShader(rect)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14
        ..strokeCap = StrokeCap.round;

      canvas.drawArc(rect, startAngle, activeSweep, false, activePaint);
    }

    // Optional thin outer progress ring during Quick Speed Test.
    if (outerProgress != null && outerProgress! > 0) {
      final outerRect = Rect.fromCircle(center: center, radius: radius + 12);
      final outerPaint = Paint()
        ..color = activeColor.withOpacity(0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        outerRect,
        startAngle,
        totalSweep * outerProgress!.clamp(0.0, 1.0),
        false,
        outerPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpeedGaugePainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.activeColor != activeColor ||
        oldDelegate.outerProgress != outerProgress;
  }
}
