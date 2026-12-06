import 'package:flutter/foundation.dart';

/// Google AdMob App ID and Ad Unit IDs for NetWatch: Live Speed & Data.
///
/// Automatically uses Google's official Test Ad Unit IDs during debug builds
/// ([kDebugMode]) to prevent AdMob invalid-traffic policy violations, and
/// switches to your live production IDs in `--release` builds.
class AdMobConstants {
  AdMobConstants._();

  /// Production AdMob Application ID (configured in AndroidManifest & Info.plist).
  static const String appId = 'ca-app-pub-9171274707010006~8461309794';

  // --- Production Ad Unit IDs ---
  static const String _prodBannerId =
      'ca-app-pub-9171274707010006/9311357031';
  static const String _prodInterstitialId =
      'ca-app-pub-9171274707010006/3731727290';
  static const String _prodNativeId =
      'ca-app-pub-9171274707010006/4798551907';
  static const String _prodRewardedId =
      'ca-app-pub-9171274707010006/3540155601';

  // --- Official Google AdMob Test IDs (used automatically in Debug mode) ---
  static const String _testAndroidBannerId =
      'ca-app-pub-3940256099942544/6300978111';
  static const String _testIosBannerId =
      'ca-app-pub-3940256099942544/2934735716';

  static const String _testAndroidInterstitialId =
      'ca-app-pub-3940256099942544/1033173712';
  static const String _testIosInterstitialId =
      'ca-app-pub-3940256099942544/4411468910';

  static const String _testAndroidNativeId =
      'ca-app-pub-3940256099942544/2247696110';
  static const String _testIosNativeId =
      'ca-app-pub-3940256099942544/3986624511';

  static const String _testAndroidRewardedId =
      'ca-app-pub-3940256099942544/5224354917';
  static const String _testIosRewardedId =
      'ca-app-pub-3940256099942544/1712485313';

  static bool get isSupportedPlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  static bool get _isIOS =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static String get bannerAdUnitId {
    if (kDebugMode) {
      return _isIOS ? _testIosBannerId : _testAndroidBannerId;
    }
    return _prodBannerId;
  }

  static String get interstitialAdUnitId {
    if (kDebugMode) {
      return _isIOS ? _testIosInterstitialId : _testAndroidInterstitialId;
    }
    return _prodInterstitialId;
  }

  static String get nativeAdUnitId {
    if (kDebugMode) {
      return _isIOS ? _testIosNativeId : _testAndroidNativeId;
    }
    return _prodNativeId;
  }

  static String get rewardedAdUnitId {
    if (kDebugMode) {
      return _isIOS ? _testIosRewardedId : _testAndroidRewardedId;
    }
    return _prodRewardedId;
  }
}
