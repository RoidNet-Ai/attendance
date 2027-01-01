import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Owner rules that must never regress (Muhammad, 2026-12-29/30).
void main() {
  String read(String path) => File(path).readAsStringSync();

  test('double-press back to exit is wired in the shell', () {
    final app = read('lib/app.dart');
    expect(app, contains('PopScope'));
    expect(app, contains('exitAgain'));
    expect(app, contains('Duration(seconds: 2)'));
    expect(app, contains('SystemNavigator.pop'));
    final l10n = read('lib/core/l10n.dart');
    expect(l10n, contains('Press back again to exit'));
    expect(l10n, contains('اضغط مرة ثانية للخروج'));
  });

  test('all five ad formats are wired, Pro removes them', () {
    expect(read('lib/core/ads/banner_ad_bar.dart'), contains('BannerAd'));
    expect(
      read('lib/core/ads/fullscreen_ads.dart'),
      contains('InterstitialAd'),
    );
    expect(read('lib/core/ads/fullscreen_ads.dart'), contains('AppOpenAd'));
    expect(read('lib/core/ads/rewarded_ad.dart'), contains('RewardedAd'));
    expect(read('lib/core/ads/native_ad_card.dart'), contains('NativeAd'));
    expect(read('lib/core/ads/native_ad_card.dart'), contains('listTile'));
    // Native main asset renders in a real MediaView on both platforms.
    expect(
      read(
        'android/app/src/main/kotlin/com/roidnet/attendance/'
        'ListTileNativeAdFactory.kt',
      ),
      contains('MediaView'),
    );
    expect(read('ios/Runner/AppDelegate.swift'), contains('MediaView'));
    // No wasteful preload loops: load once, guard on the cached ad.
    expect(read('lib/core/ads/fullscreen_ads.dart'), contains('_interstitial != null'));
  });

  test('paywall close shows discount with real products', () {
    final paywall = read('lib/ui/paywall.dart');
    expect(paywall, contains('discount: true'));
    expect(paywall, contains('Billing.packages(discount:'));
    final iap = read('lib/core/iap_config.dart');
    for (final id in [
      'pro_weekly',
      'pro_monthly',
      'pro_yearly',
      'pro_lifetime',
      'pro_yearly_discount',
      'pro_lifetime_discount',
    ]) {
      expect(iap, contains(id));
    }
  });

  test('discount sheet reads the discount offering, no template residue', () {
    final billing = read('lib/core/billing.dart');
    expect(billing, contains('discountOfferingId'));
    expect(billing, isNot(contains('freeVehicles')));
    expect(read('lib/core/iap_config.dart'), isNot(contains('mileage')));
    expect(File('lib/core/guest_summary.dart').existsSync(), isFalse);
    expect(File('lib/core/year_summary.dart').existsSync(), isFalse);
  });

  test('settings version matches pubspec, rate uses official review UI', () {
    final pubspec = read('pubspec.yaml');
    final version =
        RegExp(r'version: ([0-9.]+)').firstMatch(pubspec)!.group(1);
    expect(read('lib/ui/settings_page.dart'), contains("value: '$version'"));
    expect(read('lib/core/review_prompt.dart'), contains('requestReview'));
    expect(read('lib/ui/settings_page.dart'),
        contains('ReviewPrompt.openStoreListing'));
  });

  test('contact by market, number never shown as text', () {
    final settings = read('lib/ui/settings_page.dart');
    expect(settings, contains('contactEmail'));
    expect(settings, contains('contactWhatsApp'));
    expect(settings, isNot(contains('963933025098')));
    expect(settings, isNot(contains('905510185488')));
  });

  test('no Arabic-Indic digits in UI strings', () {
    final l10n = read('lib/core/l10n.dart');
    for (final d in ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩']) {
      // The latinDigits table lists them as escapes, not literals.
      expect(l10n.contains(d), isFalse, reason: 'Arabic-Indic digit $d');
    }
  });

  test('attendance is the first tab', () {
    final spec = read('assets/spec.json');
    expect(spec.indexOf('"attendance"'), lessThan(spec.indexOf('"plan"')));
    expect(read('lib/ui/attendance_page.dart'), contains('attAllPresent'));
  });
}
