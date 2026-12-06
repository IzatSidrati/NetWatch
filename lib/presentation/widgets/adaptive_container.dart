import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';

/// Responsive wrapper that keeps mobile layouts edge-to-edge while centering
/// the dashboard to [AppConstants.webMaxDashboardWidth] (600px) on Web desktop
/// and wide tablets.
class AdaptiveContainer extends StatelessWidget {
  const AdaptiveContainer({
    super.key,
    required this.child,
    this.maxWidth = AppConstants.webMaxDashboardWidth,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
