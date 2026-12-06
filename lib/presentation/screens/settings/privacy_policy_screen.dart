import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/constants/app_constants.dart';
import '../../widgets/adaptive_container.dart';

/// In-app Privacy Policy screen for NetWatch: Live Speed & Data.
/// Displays clear data-handling disclosures and support contact email
/// without exposing external repository URLs to end users.
class PrivacyPolicyScreen extends StatelessWidget {
  const PrivacyPolicyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Privacy Policy'),
      ),
      body: AdaptiveContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      AppConstants.appFullTitle,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Last updated: December 2026',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const _PolicySection(
                      title: '1. On-Device Network Monitoring',
                      body:
                          'NetWatch measures real-time network throughput, latency (ping/jitter), and data consumption directly on your device. On Android, Usage Access and Foreground Service permissions are used solely to display live status bar speeds, 7-day Mobile vs. Wi-Fi charts, and per-app data statistics locally. Your browsing history, packet contents, and personal network traffic are never collected or uploaded to our servers.',
                    ),
                    const _PolicySection(
                      title: '2. Local Storage',
                      body:
                          'Your speed test history, speed unit preference, data cap limits, and theme selections are stored locally on your device using standard app storage. Clearing app data or uninstalling the app permanently removes this information.',
                    ),
                    const _PolicySection(
                      title: '3. Quick Speed Test Connections',
                      body:
                          'When you initiate a Quick Speed Test, NetWatch performs standard HTTP download, upload, and ping requests against global CDN test endpoints (such as Cloudflare Edge) to calculate your connection speed.',
                    ),
                    const _PolicySection(
                      title: '4. Advertising (Google AdMob)',
                      body:
                          'The free version of NetWatch displays advertisements served by Google AdMob (Banner, Interstitial, Native, and optional Rewarded ads). Google AdMob may collect device identifiers and diagnostic signals in accordance with Google\'s Privacy Policy and your regional consent choices (such as GDPR/UMP in the EEA & UK). Upgrading to NetWatch Pro removes ads.',
                    ),
                    const _PolicySection(
                      title: '5. Children\'s Privacy',
                      body:
                          'NetWatch is a general utility application and is not directed to children under 13. We do not knowingly collect personal information from children.',
                    ),
                    const _PolicySection(
                      title: '6. Contact & Support',
                      body:
                          'If you have any questions, privacy requests, or feedback regarding NetWatch, please contact us at:',
                    ),
                    const SizedBox(height: 6),
                    InkWell(
                      onTap: () {
                        Clipboard.setData(
                          const ClipboardData(text: AppConstants.supportEmail),
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Email copied: ${AppConstants.supportEmail}',
                            ),
                          ),
                        );
                      },
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.primaryContainer
                              .withOpacity(0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.email_outlined,
                              size: 18,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                AppConstants.supportEmail,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            Icon(
                              Icons.copy_rounded,
                              size: 16,
                              color: theme.colorScheme.primary,
                            ),
                          ],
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

class _PolicySection extends StatelessWidget {
  const _PolicySection({
    required this.title,
    required this.body,
  });

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            body,
            style: theme.textTheme.bodySmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
