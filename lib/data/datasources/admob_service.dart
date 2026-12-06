import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/constants/admob_constants.dart';

/// Centralized, Web-safe Google AdMob manager handling SDK initialization,
/// Interstitial ads, and Rewarded ads.
///
/// On Web (`kIsWeb`), all methods safely no-op so Chrome builds never crash.
class AdMobService {
  AdMobService._();

  static final AdMobService instance = AdMobService._();

  bool _initialized = false;
  InterstitialAd? _interstitialAd;
  RewardedAd? _rewardedAd;
  DateTime? _lastInterstitialShownAt;

  /// Minimum cooldown between interstitial ads to keep UX smooth.
  static const Duration _interstitialCooldown = Duration(minutes: 2);

  Future<void> initialize() async {
    if (_initialized || !AdMobConstants.isSupportedPlatform) return;
    try {
      await _requestUmpConsent();
      final canRequestAds = await ConsentInformation.instance.canRequestAds();
      if (canRequestAds) {
        await MobileAds.instance.initialize();
        _initialized = true;
        loadInterstitial();
        loadRewarded();
      }
    } catch (_) {
      // Fallback: initialize SDK directly if UMP is unreachable (e.g. non-EEA).
      try {
        await MobileAds.instance.initialize();
        _initialized = true;
        loadInterstitial();
        loadRewarded();
      } catch (_) {}
    }
  }

  /// Requests Google UMP (GDPR / EEA & UK) consent before loading ads.
  Future<void> _requestUmpConsent() async {
    final completer = Completer<void>();
    final params = ConsentRequestParameters();

    ConsentInformation.instance.requestConsentInfoUpdate(
      params,
      () async {
        ConsentForm.loadAndShowConsentFormIfRequired((_) {
          if (!completer.isCompleted) completer.complete();
        });
      },
      (_) {
        if (!completer.isCompleted) completer.complete();
      },
    );

    await completer.future.timeout(
      const Duration(seconds: 6),
      onTimeout: () {},
    );
  }

  /// Opens the Google UMP Privacy Options form (for EEA/UK users in Settings).
  Future<bool> showPrivacyOptionsForm() async {
    if (!AdMobConstants.isSupportedPlatform) return false;
    final completer = Completer<bool>();
    try {
      ConsentForm.showPrivacyOptionsForm((formError) {
        if (!completer.isCompleted) completer.complete(formError == null);
      });
    } catch (_) {
      if (!completer.isCompleted) completer.complete(false);
    }
    return completer.future;
  }

  /// Preloads an Interstitial Ad.
  void loadInterstitial() {
    if (!AdMobConstants.isSupportedPlatform || !_initialized) return;
    if (_interstitialAd != null) return;

    InterstitialAd.load(
      adUnitId: AdMobConstants.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
        },
        onAdFailedToLoad: (_) {
          _interstitialAd = null;
        },
      ),
    );
  }

  /// Shows an Interstitial Ad if loaded and cooldown has elapsed.
  /// Automatically skipped when [isProUnlocked] is true or on Web.
  Future<void> showInterstitialIfReady({required bool isProUnlocked}) async {
    if (isProUnlocked || !AdMobConstants.isSupportedPlatform) return;

    final now = DateTime.now();
    if (_lastInterstitialShownAt != null &&
        now.difference(_lastInterstitialShownAt!) < _interstitialCooldown) {
      return;
    }

    final ad = _interstitialAd;
    if (ad == null) {
      loadInterstitial();
      return;
    }

    _interstitialAd = null;
    _lastInterstitialShownAt = now;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitial();
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        loadInterstitial();
      },
    );

    await ad.show();
  }

  /// Preloads a Rewarded Ad.
  void loadRewarded() {
    if (!AdMobConstants.isSupportedPlatform || !_initialized) return;
    if (_rewardedAd != null) return;

    RewardedAd.load(
      adUnitId: AdMobConstants.rewardedAdUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
        },
        onAdFailedToLoad: (_) {
          _rewardedAd = null;
        },
      ),
    );
  }

  bool get isRewardedReady => _rewardedAd != null;

  /// Displays a Rewarded Ad and invokes [onRewardEarned] once the user
  /// completes watching it. Returns `false` if unavailable (e.g. Web/offline).
  Future<bool> showRewardedAd({
    required VoidCallback onRewardEarned,
  }) async {
    if (!AdMobConstants.isSupportedPlatform) return false;

    final ad = _rewardedAd;
    if (ad == null) {
      loadRewarded();
      return false;
    }

    _rewardedAd = null;
    final completer = Completer<bool>();
    bool rewarded = false;

    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewarded();
        if (!completer.isCompleted) completer.complete(rewarded);
      },
      onAdFailedToShowFullScreenContent: (ad, _) {
        ad.dispose();
        loadRewarded();
        if (!completer.isCompleted) completer.complete(false);
      },
    );

    await ad.show(
      onUserEarnedReward: (_, __) {
        rewarded = true;
        onRewardEarned();
      },
    );

    return completer.future;
  }

  void dispose() {
    _interstitialAd?.dispose();
    _rewardedAd?.dispose();
    _interstitialAd = null;
    _rewardedAd = null;
  }
}
