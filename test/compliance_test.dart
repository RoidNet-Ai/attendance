import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The fleet standard, checked at build time.
///
/// Ads are non-personalised, App Tracking Transparency is never requested, the
/// privacy manifest declares no tracking, and no test ad unit is shipped.
/// Comments are prose, not code. The ad_config in this fleet documents the rule
/// with the words "AdRequest() is a personalised request" in a doc comment, and
/// a scan over raw text reads that sentence as an offending call - a red build
/// on a file that is correct. Strip comments before scanning.
String _code(String s) {
  final noBlock = s.replaceAll(RegExp(r'/\*[\s\S]*?\*/'), '');
  return noBlock
      .split('\n')
      .map((line) {
        final i = line.indexOf('//');
        return i >= 0 ? line.substring(0, i) : line;
      })
      .join('\n');
}

void main() {
  test('ads and tracking standard', () {
    final offenders = <String>[];

    final lib = Directory('lib');
    if (lib.existsSync()) {
      for (final f in lib.listSync(recursive: true).whereType<File>()) {
        if (!f.path.endsWith('.dart')) continue;
        final t = _code(f.readAsStringSync());
        if (t.contains('requestTrackingAuthorization') ||
            t.contains('AppTrackingTransparency') ||
            t.contains('app_tracking_transparency')) {
          offenders.add('${f.path}: App Tracking Transparency');
        }
        for (final m in RegExp(r'AdRequest\(([^()]*)\)').allMatches(t)) {
          if (!m.group(1)!.contains('nonPersonalizedAds: true')) {
            offenders.add('${f.path}: AdRequest without nonPersonalizedAds: true');
          }
        }
        if (RegExp(r"ca-app-pub-3940256099942544/\d+").hasMatch(t)) {
          // One place may carry Google's test units: the ad config's proof
          // path, which a release build cannot compile in.
          final isProofHome = f.path.endsWith('ad_config.dart') &&
              t.contains('proofMode') &&
              t.contains('!kReleaseMode');
          if (!isProofHome) {
            offenders.add('${f.path}: Google test ad unit outside the proof path');
          }
        }
      }
    }

    final plist = File('ios/Runner/Info.plist');
    if (plist.existsSync() && plist.readAsStringSync().contains('NSUserTrackingUsageDescription')) {
      offenders.add('ios/Runner/Info.plist: NSUserTrackingUsageDescription');
    }

    final manifest = File('ios/Runner/PrivacyInfo.xcprivacy');
    if (manifest.existsSync()) {
      final m = manifest.readAsStringSync();
      if (RegExp(r'<key>NSPrivacyTracking</key>\s*<true\s*/>').hasMatch(m)) {
        offenders.add('PrivacyInfo.xcprivacy: NSPrivacyTracking true');
      }
      if (m.contains('NSPrivacyAccessedAPICategoryFileTimestamp')) {
        offenders.add('PrivacyInfo.xcprivacy: FileTimestamp declared, no app reads timestamps');
      }
    }

    expect(offenders, isEmpty, reason: offenders.join('\n'));
  });
}
