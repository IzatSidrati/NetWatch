import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/admob_constants.dart';
import '../../../core/theme/pro_theme_palette.dart';
import '../../../data/datasources/admob_service.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/adaptive_container.dart';

/// Dedicated upgrade screen for "NetWatch Pro (Remove Ads & Custom Themes)".
class ProUpgradeScreen extends ConsumerStatefulWidget {
  const ProUpgradeScreen({super.key});

  @override
  ConsumerState<ProUpgradeScreen> createState() => _ProUpgradeScreenState();
}

class _ProUpgradeScreenState extends ConsumerState<ProUpgradeScreen> {
  int _selectedPlan = 1; // 0 = Monthly, 1 = Lifetime

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);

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
                    theme.colorScheme.tertiary,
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
                  const Text(
                    'Upgrade to NetWatch Pro',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Zero ads, exclusive telemetry color palettes, and unlimited speed test analytics.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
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
                      title: '100% Ad-Free Experience',
                      subtitle:
                          'Clean, distraction-free dashboard across all platforms.',
                    ),
                    SizedBox(height: 14),
                    _FeatureRow(
                      icon: Icons.palette_rounded,
                      title: 'Custom Telemetry Themes',
                      subtitle:
                          'Unlock Cyber Violet, Ocean Cyan, and Sunset Amber palettes.',
                    ),
                    SizedBox(height: 14),
                    _FeatureRow(
                      icon: Icons.speed_rounded,
                      title: 'Unlimited Speed Test History',
                      subtitle:
                          'Keep detailed historical ping, jitter, and throughput logs.',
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
                        title: Text(p.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        subtitle: Text(p.subtitle),
                        trailing: settings.isProUnlocked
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
                            : Icon(
                                p.isProOnly
                                    ? Icons.lock_outline_rounded
                                    : Icons.check_circle_outline_rounded,
                                size: 20,
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            if (settings.isProUnlocked)
              FilledButton.icon(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.verified_rounded),
                label: const Text('NetWatch Pro is Active'),
              )
            else ...[
              Row(
                children: [
                  Expanded(
                    child: _PlanCard(
                      title: 'Monthly',
                      price: '\$1.99 / mo',
                      badge: 'Flexible',
                      selected: _selectedPlan == 0,
                      onTap: () => setState(() => _selectedPlan = 0),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _PlanCard(
                      title: 'Lifetime',
                      price: '\$6.99 once',
                      badge: 'Best Value',
                      selected: _selectedPlan == 1,
                      onTap: () => setState(() => _selectedPlan = 1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: () async {
                  await ref.read(settingsProvider.notifier).unlockPro();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'Welcome to NetWatch Pro! Custom themes unlocked.',
                        ),
                      ),
                    );
                  }
                },
                child: Text(
                  _selectedPlan == 1
                      ? 'Unlock Lifetime Pro — \$6.99'
                      : 'Subscribe Monthly — \$1.99/mo',
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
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
                      await ref.read(settingsProvider.notifier).unlockPro();
                    },
                  );
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          shown
                              ? 'Reward earned! Custom Pro Themes unlocked.'
                              : 'Ad is loading, please try again in a moment.',
                        ),
                      ),
                    );
                  }
                },
                icon: const Icon(Icons.play_circle_outline_rounded),
                label: const Text('Watch Video Ad to Unlock Pro Themes'),
              ),
              const SizedBox(height: 6),
              TextButton(
                onPressed: () async {
                  await ref.read(settingsProvider.notifier).unlockPro();
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Pro purchase restored.')),
                    );
                  }
                },
                child: const Text('Restore Purchases'),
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

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    required this.title,
    required this.price,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  final String title;
  final String price;
  final String badge;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          color: selected
              ? theme.colorScheme.primaryContainer.withOpacity(0.45)
              : theme.cardTheme.color,
          border: Border.all(
            color: selected
                ? theme.colorScheme.primary
                : theme.colorScheme.outlineVariant.withOpacity(0.5),
            width: selected ? 2 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withOpacity(0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                badge,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              price,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
