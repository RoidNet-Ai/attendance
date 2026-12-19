import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/store.dart';
import 'package:attendance/report/export.dart';

/// The class record is the file a teacher hands to a head of department: one
/// row per student with the seat, the register counted by outcome, and the marks
/// with their average. Everything on it is already on a screen; the point is
/// that it leaves the phone.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppController> boot({bool withRoster = true}) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'extra_seeded_lessons': true,
      'extra_seeded_criteria': true,
      'extra_seeded_marks': true,
      'records_students': jsonEncode(withRoster
          ? [
              {'id': 's1', 'student': 'Ali Hassan', 'row': 1, 'seat': 1},
              {'id': 's2', 'student': 'Mariam Yusuf', 'row': 1, 'seat': 2},
            ]
          : []),
      'records_marks': jsonEncode([
        {'id': 'm1', 'studentId': 's1', 'student': 'Ali Hassan', 'score': 320, 'outOf': 400, 'date': '2026-12-18'},
        {'id': 'm2', 'studentId': 's1', 'student': 'Ali Hassan', 'score': 360, 'outOf': 400, 'date': '2026-12-19'},
      ]),
      'records': jsonEncode([
        {'id': 'r1', 'student': 'Ali Hassan', 'class': '8B', 'date': '2026-12-19', 'status': 'present'},
        {'id': 'r2', 'student': 'Ali Hassan', 'class': '8B', 'date': '2026-12-18', 'status': 'late'},
        {'id': 'r3', 'student': 'Mariam Yusuf', 'class': '8B', 'date': '2026-12-19', 'status': 'absent'},
      ]),
    });
    return AppController.load();
  }

  test('the class record has one row per student with the numbers', () {
    return boot().then((c) {
      final rows = classRecordRows(c);
      expect(rows.length, 2);
      final ali = rows.firstWhere((r) => r['name'] == 'Ali Hassan');
      expect(ali['present'], '1');
      expect(ali['late'], '1');
      expect(ali['absent'], '0');
      expect(ali['marks'], '2');
      // 320/400 and 360/400 average to 85%.
      expect(ali['average'], '85%');
      final mariam = rows.firstWhere((r) => r['name'] == 'Mariam Yusuf');
      expect(mariam['absent'], '1');
      expect(mariam['marks'], '0');
      expect(mariam['average'], '');
    });
  });

  testWidgets('the class record is a file a teacher can open', (tester) async {
    final c = await boot();
    // The pdf writer does real work off the test's fake clock, so the export
    // runs outside it; inside, the await never returns and the test reads as a
    // hang rather than a failure.
    final file = await tester.runAsync(
      () => buildClassRecord(c, into: Directory('/tmp')),
    );
    expect(file, isNotNull);
    final bytes = await tester.runAsync(() => file!.readAsBytes()) ?? <int>[];
    expect(bytes.length, greaterThan(1000), reason: 'an empty PDF is a lie');
    expect(file!.path.endsWith('class-record.pdf'), isTrue);
  });

  test('an app with no class list has no class record to give', () async {
    final c = await boot(withRoster: false);
    expect(classRecordRows(c), isEmpty);
  });
}
