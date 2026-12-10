import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/admob_constants.dart';
import '../../../core/theme/pro_theme_palette.dart';
import '../../../data/datasources/admob_service.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/adaptive_container.dart';

/// NetWatch Pro screen (24-Hour Rewarded Ad Pass).
/// Clearly informs users that watching 1 short video unlocks an ad-free
/// experience and all custom telemetry themes for 24 hours.
class ProUpgradeScreen extends ConsumerWidget {
  const ProUpgradeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final isProActive = settings.isProActive;
    final remaining = settings.proRemainingLabel;

    return Scaffold(
      appBar: AppBar(
        title: const Text('NetWatch Pro'),
      ),
      body: AdaptiveContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.secondary,
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.workspace_premium_rounded,
                    size: 52,
                    color: Colors.white,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isProActive
                        ? '24-Hour Pro Pass Active'
                        : 'Unlock 24-Hour Pro Pass',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isProActive && remaining.isNotEmpty
                        ? 'Enjoy an ad-free dashboard & all custom themes ($remaining).'
                        : 'Watch 1 short sponsored video to enjoy an ad-free experience and all custom themes for 24 hours.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.92),
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Feature checklist
            const Card(
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Column(
                  children: [
                    _FeatureRow(
                      icon: Icons.block_rounded,
                      title: '24-Hour Ad-Free Experience',
                      subtitle:
                          'Hides all Banner, Native, and Interstitial ads for 24 hours.',
                    ),
                    SizedBox(height: 14),
                    _FeatureRow(
                      icon: Icons.palette_rounded,
                      title: 'Custom Telemetry Themes',
                      subtitle:
                          'Unlock Emerald Telemetry, Cyber Violet, and Sunset Amber palettes for 24 hours.',
                    ),
                    SizedBox(height: 14),
                    _FeatureRow(
                      icon: Icons.schedule_rounded,
                      title: 'Transparent 24-Hour Pass',
                      subtitle:
                          'Ads automatically resume after 24 hours. Watch again anytime to renew your pass for free.',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Custom Themes Preview
            Card(
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Included Pro Themes',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ...ProThemePalette.all.map(
                      (p) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: p.seedColor,
                          child: const Icon(Icons.color_lens_rounded,
                              color: Colors.white, size: 18),
                        ),
                        title: Text(
                          p.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: Text(p.subtitle),
                        trailing: isProActive || !p.isProOnly
                            ? Radio<String>(
                                value: p.id,
                                groupValue: settings.proThemeId,
                                onChanged: (id) {
                                  if (id != null) {
                                    ref
                                        .read(settingsProvider.notifier)
                                        .selectProTheme(id);
                                  }
                                },
                              )
                            : const Icon(
                                Icons.lock_outline_rounded,
                                size: 20,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            if (isProActive) ...[
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.verified_rounded),
                label: Text(
                  remaining.isNotEmpty
                      ? 'Pro Active ($remaining)'
                      : 'NetWatch Pro is Active',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Your 24-hour Pro Pass is active. Standard ads will automatically return once the timer expires.',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ] else ...[
              FilledButton.icon(
                onPressed: () async {
                  if (!AdMobConstants.isSupportedPlatform) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Rewarded video ads are available on Android & iOS.',
                        ),
                      ),
                    );
                    return;
                  }
                  final shown = await AdMobService.instance.showRewardedAd(
                    onRewardEarned: () async {
                      await ref
                          .read(settingsProvider.notifier)
                          .unlockProFor24Hours();
                    },
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          shown
                              ? 'Reward earned! NetWatch Pro is active for 24 hours.'
                              : 'Ad is loading, please try again in a moment.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.play_circle_filled_rounded),
                label: const Text('Watch Video Ad — Unlock 24h Pro Free'),
              ),
              const SizedBox(height: 10),
              Text(
                'Valid for 24 hours per video · Ads resume automatically after 24 hours · No payment required.',
                textAlign: TextAlign.center,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _FeatureRow extends StatelessWidget {
  const _FeatureRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
