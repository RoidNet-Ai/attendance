// The listing states one number that comes from the app: how many register
// entries the free tier holds. It lives in assets/spec.json as freeLimit, and
// both full descriptions - English and Arabic - state it. This test fails on the
// commit that changes the limit while the listing still says the old figure,
// instead of letting the store show a number that was true last term.
//
// The guard next door (checks/store_listing.py) reads the limits: length, price,
// the word "free". This reads the counts. A listing can pass the guard and still
// advertise the wrong size, which is the drift that has no length to trip.
//
// docs/store-copy.md is generated from the spec, so it is read here too: a hand
// edit of that file is the other way the two go out of step.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every integer in a listing string, thousands separators removed, so "1,300"
/// and "1300" read the same and an Arabic string with Latin digits reads too.
List<int> _numbers(String text) {
  final out = <int>[];
  for (final m in RegExp(r'\d[\d.,]*\d|\d').allMatches(text)) {
    final v = int.tryParse(m.group(0)!.replaceAll(RegExp(r'[.,]'), ''));
    if (v != null) out.add(v);
  }
  return out;
}

void main() {
  final spec = jsonDecode(File('assets/spec.json').readAsStringSync())
      as Map<String, dynamic>;
  final limit = spec['freeLimit'] as int;

  test('the free limit is a positive count', () {
    expect(limit, greaterThan(0), reason: 'freeLimit is $limit in the spec');
  });

  test('both full descriptions state the free limit', () {
    for (final field in ['descriptionEn', 'descriptionAr']) {
      final text = (spec[field] as String?) ?? '';
      expect(text, isNotEmpty,
          reason: '$field is empty: an empty one is an app that cannot be '
              'listed in that language');
      expect(_numbers(text), contains(limit),
          reason: '$field does not state $limit register entries '
              '(found ${_numbers(text)})');
    }
  });

  test('the generated store copy states the same limit', () {
    final copy = File('docs/store-copy.md').readAsStringSync();
    final en = copy.split('English:\n\n')[1].split('\n\nArabic:')[0];
    final ar = copy.split('Arabic:\n\n')[1].split('\n\n## App Store')[0];
    expect(_numbers(en), contains(limit),
        reason: 'docs/store-copy.md English does not state $limit '
            '(found ${_numbers(en)})');
    expect(_numbers(ar), contains(limit),
        reason: 'docs/store-copy.md Arabic does not state $limit '
            '(found ${_numbers(ar)})');
  });
}
