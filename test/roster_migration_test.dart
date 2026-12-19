import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:attendance/data/store.dart';

/// An attendance install already holds registers written before the app had a
/// roster. Those rows name a child in a text field, and a merged app that
/// ignored them would open on an empty class and orphan every register the
/// teacher has taken. This opens the old shape and checks what she sees.
void main() {
  Map<String, dynamic> line(String id, String student, String date) => {
        'id': id,
        'createdAt': '2026-12-01T08:00:00.000',
        'updatedAt': '2026-12-01T08:00:00.000',
        'student': student,
        'class': '7B',
        'date': date,
        'status': 'present',
        'minutesLate': 0,
        'reason': '',
        'notified': false,
        'notes': '',
      };

  testWidgets('an old register arrives as a roster, once', (tester) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'records': jsonEncode([
        line('1', 'Mona Saleh', '2026-12-14'),
        line('2', 'Omar Haddad', '2026-12-14'),
        line('3', 'Mona Saleh', '2026-12-15'),
      ]),
    });
    final c = await AppController.load();

    expect(c.records.length, 3, reason: 'the register itself is untouched');
    expect(c.rosterNames, containsAll(<String>['Mona Saleh', 'Omar Haddad']));
    expect(c.rosterNames.where((n) => n == 'Mona Saleh').length, 1,
        reason: 'one child, one roster row');
    expect(c.rosterStore, isNotNull);
    for (final r in c.records) {
      expect(c.rosterNames, contains('${r['student']}'),
          reason: 'no register line names a child the roster does not hold');
    }

    final rows = [
      for (final r in c.extraRecordsOf(c.rosterStore!.id))
        if ('${r['student']}' != 'Omar Haddad') r,
    ];
    await c.replaceExtra(c.rosterStore!.id, rows);
    final reopened = await AppController.load();
    expect(reopened.rosterNames, isNot(contains('Omar Haddad')),
        reason: 'a child removed from the roster must not be re-migrated');
    expect(reopened.rosterNames, contains('Mona Saleh'));
  });

  testWidgets('a name added to a register joins the roster', (tester) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'records': '[]',
      'extra_seeded_students': true,
      'roster_migrated': true,
    });
    final c = await AppController.load();
    expect(c.rosterNames, isEmpty);
    final added = await c.ensureOnRoster('Layla Nasser');
    expect(added, isTrue);
    expect(c.rosterNames, contains('Layla Nasser'));
    final again = await c.ensureOnRoster('Layla Nasser');
    expect(again, isFalse, reason: 'the same child is not seated twice');
    expect(c.rosterNames.where((n) => n == 'Layla Nasser').length, 1);
  });
}
