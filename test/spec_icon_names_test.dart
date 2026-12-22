import 'dart:convert';
import 'dart:io';

import 'package:attendance/core/theme.dart';
import 'package:flutter_test/flutter_test.dart';

/// Regression guard: a spec icon name with no case in iconFor() falls through
/// to the default, and the tab draws a hollow ring instead of its glyph.
///
/// On 22 December the Plan and Mark tabs shipped that way: the spec named
/// 'calendar' and 'rubric', the switch had an arm for neither, and every test
/// passed because it asserted the tab existed, not that the glyph resolved.
void main() {
  test('every icon name the spec names has its own glyph', () {
    final spec =
        jsonDecode(File('assets/spec.json').readAsStringSync()) as Map<String, dynamic>;

    final names = <String>{};
    void walk(Object? node) {
      if (node is Map) {
        for (final entry in node.entries) {
          if (entry.key == 'icon' && entry.value is String) {
            names.add(entry.value as String);
          } else {
            walk(entry.value);
          }
        }
      } else if (node is List) {
        for (final node2 in node) {
          walk(node2);
        }
      }
    }

    walk(spec);
    expect(names, isNotEmpty, reason: 'the spec names no icons at all');

    // A name nothing can be called: whatever iconFor() returns for it is the
    // default arm, so a real name that returns the same thing has no case.
    const unmapped = '__no_icon_is_named_this__';
    final fallback = iconFor(unmapped);
    final fallbackSelected = iconFor(unmapped, filled: true);

    for (final name in names) {
      expect(iconFor(name), isNot(fallback),
          reason: "spec icon '$name' has no case in iconFor()");
      expect(iconFor(name, filled: true), isNot(fallbackSelected),
          reason: "spec icon '$name' has no selected case in iconFor()");
    }
  });
}
