import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../widgets/ad_banner_widget.dart';
import '../widgets/adaptive_container.dart';
import 'dashboard/dashboard_screen.dart';
import 'data_apps/data_apps_screen.dart';
import 'settings/settings_screen.dart';

/// Root 3-tab navigation shell with Material 3 NavigationBar and centered
/// desktop Web framing (`max-width: 600px`).
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  static const _titles = [
    AppConstants.appFullTitle,
    'Data & Apps',
    'Settings & Pro',
  ];

  void _selectTab(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(kToolbarHeight),
        child: AdaptiveContainer(
          child: AppBar(
            title: Row(
              children: [
                if (_selectedIndex == 0) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(9),
                    child: Image.asset(
                      'assets/images/app_logo.png',
                      width: 32,
                      height: 32,
                      fit: BoxFit.cover,
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    _titles[_selectedIndex],
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          DashboardScreen(onNavigateToDataTab: () => _selectTab(1)),
          DataAppsScreen(onNavigateToSettings: () => _selectTab(2)),
          const SettingsScreen(),
        ],
      ),
      bottomNavigationBar: Material(
        color: theme.navigationBarTheme.backgroundColor,
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1.0,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: AppConstants.webMaxDashboardWidth,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AdBannerWidget(),
                  NavigationBar(
                    selectedIndex: _selectedIndex,
                    onDestinationSelected: _selectTab,
                    destinations: const [
                      NavigationDestination(
                        icon: Icon(Icons.speed_outlined),
                        selectedIcon: Icon(Icons.speed_rounded),
                        label: 'Dashboard',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.data_usage_outlined),
                        selectedIcon: Icon(Icons.data_usage_rounded),
                        label: 'Data & Apps',
                      ),
                      NavigationDestination(
                        icon: Icon(Icons.tune_outlined),
                        selectedIcon: Icon(Icons.tune_rounded),
                        label: 'Settings & Pro',
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
