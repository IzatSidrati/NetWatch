import 'package:flutter/foundation.dart';

/// Web-safe platform detection without importing `dart:io`.
class PlatformInfo {
  PlatformInfo._();

  static bool get isWeb => kIsWeb;

  static bool get isAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static bool get isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static bool get supportsNativeTrafficMonitor => isAndroid;

  static String get platformLabel {
    if (isWeb) return 'Web';
    if (isAndroid) return 'Android';
    if (isIOS) return 'iOS';
    return defaultTargetPlatform.name;
  }
}
