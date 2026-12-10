import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/admob_constants.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/pro_theme_palette.dart';
import '../../../core/utils/platform_info.dart';
import '../../../data/datasources/admob_service.dart';
import '../../../domain/entities/data_cap_config.dart';
import '../../../domain/entities/speed_unit.dart';
import '../../providers/data_usage_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/adaptive_container.dart';
import 'privacy_policy_screen.dart';
import 'pro_upgrade_screen.dart';

/// Tab 3: Settings & NetWatch Pro screen.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final settings = ref.watch(settingsProvider);
    final activeThemeMode = ref.watch(activeThemeModeProvider);
    final notifier = ref.read(settingsProvider.notifier);

    return AdaptiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: [
          // NetWatch Pro Banner Card
          _ProPromoCard(
            isProActive: settings.isProActive,
            remainingLabel: settings.proRemainingLabel,
            onTap: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => const ProUpgradeScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Speed Unit Preference
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Speed Unit',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Choose how download and upload speeds are formatted across gauges, charts, and the status bar.',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<SpeedUnit>(
                      segments: const [
                        ButtonSegment(
                          value: SpeedUnit.bytesPerSecond,
                          label: Text('KB/s & MB/s'),
                        ),
                        ButtonSegment(
                          value: SpeedUnit.bitsPerSecond,
                          label: Text('Kbps & Mbps'),
                        ),
                      ],
                      selected: {settings.speedUnit},
                      onSelectionChanged: (selected) {
                        notifier.setSpeedUnit(selected.first);
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Android-only Background Status Bar Indicator Settings
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.notifications_active_rounded,
                        size: 20,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Live Status Bar Indicator',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Android',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (PlatformInfo.supportsNativeTrafficMonitor) ...[
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Show live speed in status bar'),
                      subtitle: const Text(
                        'Runs a lightweight foreground service updating every 1 second.',
                      ),
                      value: settings.backgroundIndicatorEnabled,
                      onChanged: (val) => notifier.setBackgroundIndicator(val),
                    ),
                    const Divider(height: 16),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.bar_chart_rounded),
                      title: const Text('App Usage Access Permission'),
                      subtitle: const Text(
                        'Required to read 7-day and per-app data statistics.',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => ref
                          .read(dataUsageProvider.notifier)
                          .openUsagePermissionSettings(),
                    ),
                  ] else
                    Text(
                      'Live status-bar icons are supported natively on Android. '
                      'On ${PlatformInfo.platformLabel}, NetWatch automatically uses Active Session Monitoring and Quick Speed Tests.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Data Cap Alert Configuration
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Data Cap Alert',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Switch(
                        value: settings.dataCap.enabled,
                        onChanged: (val) => notifier.updateDataCap(
                          settings.dataCap.copyWith(enabled: val),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<DataCapPeriod>(
                    segments: const [
                      ButtonSegment(
                        value: DataCapPeriod.daily,
                        label: Text('Daily'),
                      ),
                      ButtonSegment(
                        value: DataCapPeriod.monthly,
                        label: Text('Monthly'),
                      ),
                    ],
                    selected: {settings.dataCap.period},
                    onSelectionChanged: (sel) => notifier.updateDataCap(
                      settings.dataCap.copyWith(period: sel.first),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Data Limit',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        '${(settings.dataCap.limitMb / 1024).toStringAsFixed(1)} GB',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: (settings.dataCap.limitMb / 1024).clamp(1.0, 100.0),
                    min: 1,
                    max: 100,
                    divisions: 99,
                    label:
                        '${(settings.dataCap.limitMb / 1024).toStringAsFixed(0)} GB',
                    onChanged: settings.dataCap.enabled
                        ? (gb) => notifier.updateDataCap(
                              settings.dataCap.copyWith(limitMb: gb * 1024),
                            )
                        : null,
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Warning Threshold',
                        style: theme.textTheme.bodyMedium,
                      ),
                      Text(
                        '${settings.dataCap.alertThresholdPercent}%',
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  Slider(
                    value: settings.dataCap.alertThresholdPercent.toDouble(),
                    min: 50,
                    max: 95,
                    divisions: 9,
                    label: '${settings.dataCap.alertThresholdPercent}%',
                    onChanged: settings.dataCap.enabled
                        ? (pct) => notifier.updateDataCap(
                              settings.dataCap.copyWith(
                                alertThresholdPercent: pct.round(),
                              ),
                            )
                        : null,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Appearance & Custom Themes
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Appearance',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('Auto'),
                          icon: Icon(Icons.brightness_auto_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Light'),
                          icon: Icon(Icons.light_mode_rounded, size: 16),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Dark'),
                          icon: Icon(Icons.dark_mode_rounded, size: 16),
                        ),
                      ],
                      selected: {activeThemeMode},
                      onSelectionChanged: (sel) =>
                          notifier.setThemeMode(sel.first),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Accent Palette',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: ProThemePalette.all.map((p) {
                      final isSelected = settings.proThemeId == p.id;
                      final locked = p.isProOnly && !settings.isProActive;
                      return ChoiceChip(
                        selected: isSelected,
                        avatar: CircleAvatar(
                          backgroundColor: p.seedColor,
                          radius: 8,
                          child: locked
                              ? const Icon(Icons.lock,
                                  size: 10, color: Colors.white)
                              : null,
                        ),
                        label: Text(p.name),
                        onSelected: (_) {
                          if (locked) {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => const ProUpgradeScreen(),
                              ),
                            );
                          } else {
                            notifier.selectProTheme(p.id);
                          }
                        },
                      );
                    }).toList(),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Privacy & About Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Privacy & About',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.privacy_tip_outlined),
                    title: const Text('Privacy Policy'),
                    subtitle: const Text(
                      'How NetWatch handles network stats and ads',
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const PrivacyPolicyScreen(),
                        ),
                      );
                    },
                  ),
                  if (AdMobConstants.isSupportedPlatform &&
                      !settings.isProActive) ...[
                    const Divider(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.ads_click_rounded),
                      title: const Text('Ad Privacy Choices'),
                      subtitle: const Text(
                        'Manage regional ad consent preferences',
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () async {
                        final shown = await AdMobService.instance
                            .showPrivacyOptionsForm();
                        if (!shown && context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text(
                                'No additional privacy options required in your region.',
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                  const Divider(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.support_agent_rounded),
                    title: const Text('Contact Support'),
                    subtitle: const Text(AppConstants.supportEmail),
                    trailing: const Icon(Icons.copy_rounded, size: 18),
                    onTap: () {
                      Clipboard.setData(
                        const ClipboardData(text: AppConstants.supportEmail),
                      );
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Support email copied: ${AppConstants.supportEmail}',
                          ),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 8),
                  const ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.info_outline_rounded),
                    title: Text('App Version'),
                    trailing: Text(
                      'v${AppConstants.appVersion}',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProPromoCard extends StatelessWidget {
  const _ProPromoCard({
    required this.isProActive,
    required this.remainingLabel,
    required this.onTap,
  });

  final bool isProActive;
  final String remainingLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: [
              theme.colorScheme.primary,
              theme.colorScheme.tertiary,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.18),
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.workspace_premium_rounded,
                color: Colors.white,
                size: 28,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isProActive ? 'NetWatch Pro Active' : 'NetWatch Pro (24h Pass)',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    isProActive
                        ? (remainingLabel.isNotEmpty
                            ? 'Ad-free & Pro themes active · $remainingLabel'
                            : 'Ad-free & custom telemetry themes unlocked')
                        : 'Watch 1 short video for 24h Ad-Free & Custom Themes',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.9),
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                color: Colors.white, size: 16),
          ],
        ),
      ),
    );
  }
}
