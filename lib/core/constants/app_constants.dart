/// Application-wide constants for NetWatch: Live Speed & Data.
class AppConstants {
  AppConstants._();

  static const String appName = 'NetWatch';
  static const String appFullTitle = 'NetWatch: Live Speed & Data';
  static const String packageName = 'com.netwatch.speedmonitor';
  static const String appVersion = '1.0.0';
  static const String supportEmail = 'supportappsku@gmail.com';

  /// Android native MethodChannel and EventChannel identifiers.
  static const String trafficMethodChannel = 'com.netwatch.speedmonitor/traffic';
  static const String trafficEventChannel =
      'com.netwatch.speedmonitor/traffic_stream';

  /// SharedPreferences storage keys.
  static const String keySpeedUnit = 'netwatch_speed_unit';
  static const String keyThemeMode = 'netwatch_theme_mode';
  static const String keyProThemeId = 'netwatch_pro_theme_id';
  static const String keyIsProUnlocked = 'netwatch_is_pro_unlocked';
  static const String keyProUnlockedUntil = 'netwatch_pro_unlocked_until';
  static const String keyBackgroundIndicator = 'netwatch_bg_indicator';
  static const String keyDataCapConfig = 'netwatch_data_cap_config';
  static const String keySpeedTestHistory = 'netwatch_speed_test_history';
  static const String keyManualMobileBytes = 'netwatch_manual_mobile_bytes';
  static const String keyManualWifiBytes = 'netwatch_manual_wifi_bytes';

  /// Maximum width of the centered desktop web dashboard.
  static const double webMaxDashboardWidth = 600.0;

  /// Maximum number of speed test results retained locally.
  static const int maxHistoryItems = 50;
}
