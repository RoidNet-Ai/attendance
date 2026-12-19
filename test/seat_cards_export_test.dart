// Builds the seat-card PDF from a class big enough to break a page, and leaves
// the file where it can be rendered and read. A print layout is the kind of
// thing that is wrong in ways nobody sees until a teacher has sixty sheets.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:lessonplanner/data/store.dart';
import 'package:lessonplanner/report/export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('seat cards for a class of sixty', (tester) async {
    final students = <Map<String, dynamic>>[];
    for (var i = 1; i <= 60; i++) {
      students.add({
        'id': 's$i',
        'student': 'Student $i',
        'row': ((i - 1) ~/ 6) + 1,
        'seat': ((i - 1) % 6) + 1,
        'pair': '',
        'front': false,
        'added': '2026-12-01',
        'notes': '',
      });
    }
    SharedPreferences.setMockInitialValues({'records_students': jsonEncode(students)});
    final c = await AppController.load();
    // The pdf writer does real work off the test's fake clock, so the export
    // runs outside it; inside, the await never returns and the test reads as a
    // hang rather than a failure.
    final file = await tester.runAsync(
      () => buildSeatCards(c, 'students', into: Directory('/tmp')),
    );
    expect(file, isNotNull, reason: 'the export must produce a file');
    final bytes = await tester.runAsync(() => file!.readAsBytes()) ?? <int>[];
    expect(bytes.length, greaterThan(1000));
  }, timeout: const Timeout(Duration(seconds: 60)));
}
