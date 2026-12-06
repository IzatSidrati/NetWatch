import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'presentation/providers/settings_provider.dart';
import 'presentation/screens/home_shell.dart';

/// Root widget for NetWatch: Live Speed & Data.
class NetWatchApp extends ConsumerWidget {
  const NetWatchApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(activeThemeModeProvider);
    final palette = ref.watch(activePaletteProvider);

    return MaterialApp(
      title: AppConstants.appFullTitle,
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: AppTheme.light(palette),
      darkTheme: AppTheme.dark(palette),
      home: const HomeShell(),
    );
  }
}
