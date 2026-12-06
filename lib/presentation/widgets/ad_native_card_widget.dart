import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../../core/constants/admob_constants.dart';
import '../providers/settings_provider.dart';

/// Material 3 styled Native Ad card (`TemplateType.small`) that blends into
/// NetWatch's Light & Dark themes and hides automatically for Pro users / Web.
class AdNativeCardWidget extends ConsumerStatefulWidget {
  const AdNativeCardWidget({super.key});

  @override
  ConsumerState<AdNativeCardWidget> createState() => _AdNativeCardWidgetState();
}

class _AdNativeCardWidgetState extends ConsumerState<AdNativeCardWidget> {
  NativeAd? _nativeAd;
  bool _isLoaded = false;
  bool _hasStartedLoad = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_hasStartedLoad) {
      _hasStartedLoad = true;
      _loadNativeAd();
    }
  }

  void _loadNativeAd() {
    if (!AdMobConstants.isSupportedPlatform) return;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bgColor = isDark ? const Color(0xFF131926) : Colors.white;
    final textColor = theme.colorScheme.onSurface;
    final secondaryColor = theme.colorScheme.onSurfaceVariant;

    final nativeAd = NativeAd(
      adUnitId: AdMobConstants.nativeAdUnitId,
      request: const AdRequest(),
      nativeTemplateStyle: NativeTemplateStyle(
        templateType: TemplateType.small,
        mainBackgroundColor: bgColor,
        cornerRadius: 16,
        callToActionTextStyle: NativeTemplateTextStyle(
          textColor: Colors.white,
          backgroundColor: theme.colorScheme.primary,
          style: NativeTemplateFontStyle.bold,
          size: 13,
        ),
        primaryTextStyle: NativeTemplateTextStyle(
          textColor: textColor,
          backgroundColor: Colors.transparent,
          style: NativeTemplateFontStyle.bold,
          size: 14,
        ),
        secondaryTextStyle: NativeTemplateTextStyle(
          textColor: secondaryColor,
          backgroundColor: Colors.transparent,
          style: NativeTemplateFontStyle.normal,
          size: 12,
        ),
        tertiaryTextStyle: NativeTemplateTextStyle(
          textColor: secondaryColor,
          backgroundColor: Colors.transparent,
          style: NativeTemplateFontStyle.normal,
          size: 11,
        ),
      ),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() {
            _nativeAd = ad as NativeAd;
            _isLoaded = true;
          });
        },
        onAdFailedToLoad: (ad, _) {
          ad.dispose();
        },
      ),
    );

    nativeAd.load();
  }

  @override
  void dispose() {
    _nativeAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isPro = ref.watch(settingsProvider.select((s) => s.isProUnlocked));
    if (isPro || !AdMobConstants.isSupportedPlatform || !_isLoaded || _nativeAd == null) {
      return const SizedBox.shrink();
    }

    return Card(
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: 300,
          minHeight: 90,
          maxHeight: 130,
        ),
        child: AdWidget(ad: _nativeAd!),
      ),
    );
  }
}
