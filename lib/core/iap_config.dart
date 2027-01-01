import 'package:flutter/foundation.dart';

/// What this app sells: Pro, as weekly/monthly/yearly subscriptions or a
/// one-time lifetime unlock, with a real discount pair shown when the first
/// paywall is closed.
///
/// Free stays generous: one-tap marking, classes, month view, absence
/// warnings, shareable report and backup/restore, up to 300 register
/// entries (a rewarded video adds 50 more). Pro removes the ads and lifts
/// the register limit. No account, offline, data stays on the phone.
///
/// The RevenueCat SDK key comes from the build (RC_ANDROID_KEY / RC_IOS_KEY,
/// the same defines the rest of the fleet uses). No key in this file: an
/// empty key leaves billing unconfigured, which fails closed.
class IapConfig {
  IapConfig._();

  static const String entitlementId = 'pro';
  static const String defaultOfferingId = 'default';
  static const String discountOfferingId = 'discount';

  /// Fleet naming: `pro_<period>` on Google Play, and the same id behind the
  /// bundle prefix on the App Store. Billing matches either shape.
  static const String weekly = 'pro_weekly';
  static const String monthly = 'pro_monthly';
  static const String yearly = 'pro_yearly';
  static const String lifetime = 'pro_lifetime';
  static const String yearlyDiscount = 'pro_yearly_discount';
  static const String lifetimeDiscount = 'pro_lifetime_discount';
  static const List<String> productIds = [weekly, monthly, yearly, lifetime];
  static const List<String> discountProductIds = [
    yearlyDiscount,
    lifetimeDiscount,
  ];

  static const String _androidDefine = String.fromEnvironment('RC_ANDROID_KEY');
  static const String _iosDefine = String.fromEnvironment('RC_IOS_KEY');

  static String get revenueCatApiKeyAndroid => _androidDefine.trim();
  static String get revenueCatApiKeyIos => _iosDefine.trim();

  static String get revenueCatApiKey => defaultTargetPlatform == TargetPlatform.iOS
      ? revenueCatApiKeyIos
      : revenueCatApiKeyAndroid;
}
