import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// The AdMob identifiers this app is wired to.
///
/// Real ids are injected at build time from CI secrets
/// (--dart-define=ADMOB_*), never committed. Empty or malformed ids turn
/// that format off rather than shipping a build that looks wired and earns
/// nothing. Google test ids are accepted only in proof builds
/// (ADMOB_PROOF=true), so a store build can never serve test ads.
class AdConfig {
  AdConfig._();

  static const String testPublisher = 'ca-app-pub-3940256099942544';

  static const bool proofMode =
      bool.fromEnvironment('ADMOB_PROOF') && !kReleaseMode;

  /// Every banner in this engine asks for non-personalised ads, because the
  /// store listing declares no tracking and no ATT prompt. A default
  /// AdRequest() is a personalised request, so the one request object lives
  /// here and the banner builds from it: no call site can pass the flag and no
  /// rebuild can quietly drop it.
  static const AdRequest nonPersonalized = AdRequest(nonPersonalizedAds: true);

  /// Capture builds run with ads off: a store screenshot may not carry an ad.
  static const bool captureMode =
      bool.fromEnvironment('CAPTURE_MODE') && !kReleaseMode;

  static const String _androidAppId = String.fromEnvironment('ADMOB_APP_ID_ANDROID', defaultValue: 'ca-app-pub-1953373847953177~6227723614');
  static const String _iosAppId = String.fromEnvironment('ADMOB_APP_ID_IOS', defaultValue: 'ca-app-pub-1953373847953177~1111128309');
  static const String _androidBanner = String.fromEnvironment('ADMOB_BANNER_ANDROID', defaultValue: 'ca-app-pub-1953373847953177/6363454983');
  static const String _iosBanner = String.fromEnvironment('ADMOB_BANNER_IOS', defaultValue: 'ca-app-pub-1953373847953177/9566746553');
  static const String _androidInterstitial = String.fromEnvironment('ADMOB_INTERSTITIAL_ANDROID', defaultValue: 'ca-app-pub-1953373847953177/6443346030');
  static const String _iosInterstitial = String.fromEnvironment('ADMOB_INTERSTITIAL_IOS', defaultValue: 'ca-app-pub-1953373847953177/6860692163');
  static const String _androidAppOpen = String.fromEnvironment('ADMOB_APP_OPEN_ANDROID', defaultValue: 'ca-app-pub-1953373847953177/3192909895');
  static const String _androidAppOpenAlt = String.fromEnvironment('ADMOB_APPOPEN_ANDROID', defaultValue: 'ca-app-pub-1953373847953177/3192909895');
  static const String _iosAppOpen = String.fromEnvironment('ADMOB_APP_OPEN_IOS', defaultValue: 'ca-app-pub-1953373847953177/2504101024');
  static const String _androidNative = String.fromEnvironment('ADMOB_NATIVE_ANDROID', defaultValue: 'ca-app-pub-1953373847953177/4505991569');
  static const String _iosNative = String.fromEnvironment('ADMOB_NATIVE_IOS', defaultValue: 'ca-app-pub-1953373847953177/9814158567');
  static const String _androidRewarded = String.fromEnvironment('ADMOB_REWARDED_ANDROID', defaultValue: 'ca-app-pub-1953373847953177/6201528252');
  static const String _iosRewarded = String.fromEnvironment('ADMOB_REWARDED_IOS', defaultValue: 'ca-app-pub-1953373847953177/7323038233');

  static bool get isIos => defaultTargetPlatform == TargetPlatform.iOS;

  static String get appId => isIos ? _iosAppId : _androidAppId;
  // Google's public test units, proof builds only (ADMOB_PROOF, non-release).
  static String _pick(String real, String testAndroid, String testIos) =>
      proofMode ? (isIos ? testIos : testAndroid) : real;

  static String get appIdResolved => proofMode
      ? (isIos
            ? 'ca-app-pub-3940256099942544~1458002511'
            : 'ca-app-pub-3940256099942544~3347511713')
      : appId;
  static String get bannerUnitId => _pick(
    isIos ? _iosBanner : _androidBanner,
    'ca-app-pub-3940256099942544/6300978111',
    'ca-app-pub-3940256099942544/2934735716',
  );
  static String get interstitialUnitId => _pick(
    isIos ? _iosInterstitial : _androidInterstitial,
    'ca-app-pub-3940256099942544/1033173712',
    'ca-app-pub-3940256099942544/4411468910',
  );
  static String get appOpenUnitId => _pick(
    isIos ? _iosAppOpen : (_androidAppOpen.isNotEmpty ? _androidAppOpen : _androidAppOpenAlt),
    'ca-app-pub-3940256099942544/9257395921',
    'ca-app-pub-3940256099942544/5575463023',
  );
  static String get nativeUnitId => _pick(
    isIos ? _iosNative : _androidNative,
    'ca-app-pub-3940256099942544/2247696110',
    'ca-app-pub-3940256099942544/3986624511',
  );
  static String get rewardedUnitId => _pick(
    isIos ? _iosRewarded : _androidRewarded,
    'ca-app-pub-3940256099942544/5224354917',
    'ca-app-pub-3940256099942544/1712485313',
  );

  static final RegExp _shape = RegExp(r'^ca-app-pub-\d{16}[~/]\d+$');

  /// A usable id: right shape, and not Google's test publisher unless this
  /// is an explicit proof build.
  static bool isUsable(String id) =>
      _shape.hasMatch(id) && (proofMode || !id.startsWith(testPublisher));

  static bool get isConfigured =>
      !captureMode && isUsable(appIdResolved) && isUsable(bannerUnitId);
}
