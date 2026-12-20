import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/seat_class.dart';

/// Two children called Mohammed are ordinary in an Arabic class. Seating used a
/// name -> row map, so the second Mohammed took the first one's row, and the
/// pair flag or the front-row need of one child moved onto the other.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('two students with the same name are seated separately', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'extra_seeded_lessons': true,
      'extra_seeded_criteria': true,
      'extra_seeded_marks': true,
      'records_students': jsonEncode([
        {'id': 's1', 'student': 'Mohammed Ali', 'front': true, 'pair': ''},
        {'id': 's2', 'student': 'Mohammed Ali', 'front': false, 'pair': 'quiet'},
        {'id': 's3', 'student': 'Sara Idris', 'front': false, 'pair': 'quiet'},
      ]),
      'records': jsonEncode([]),
    });
    final c = await AppController.load();
    final roster = c.rosterStore!;

    await tester.pumpWidget(
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      showSeatClassSheet(context, storeId: roster.id),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    await tester.enterText(
      find.byType(TextField).first,
      'Mohammed Ali\nMohammed Ali\nSara Idris',
    );
    await tester.tap(find.text('Seat them'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final rows = c.extraRecordsOf(roster.id);
    expect(rows.length, 3, reason: 'three children, three rows');
    final seats = rows.map((r) => '${r['row']}:${r['seat']}').toSet();
    expect(seats.length, 3, reason: 'three children, three seats');
    expect(rows.map((r) => r['id']).toSet(), {'s1', 's2', 's3'});
    final s1 = rows.firstWhere((r) => r['id'] == 's1');
    final s2 = rows.firstWhere((r) => r['id'] == 's2');
    expect(s1['front'], isTrue);
    expect(s2['front'], isFalse);
    expect(s2['pair'], 'quiet');
    final a = [s2['row'] as int, s2['seat'] as int];
    final s3 = rows.firstWhere((r) => r['id'] == 's3');
    final b = [s3['row'] as int, s3['seat'] as int];
    final adjacent = (a[0] == b[0] && (a[1] - b[1]).abs() == 1) ||
        (a[1] == b[1] && (a[0] - b[0]).abs() == 1);
    expect(adjacent, isFalse, reason: 'the keep-apart pair sits together');
  });

  // A paste is the list of children being seated now, not the whole class.
  // Replacing the store with the pasted names deleted every child who was left
  // out of the paste, which is a class list losing children to a copy-and-paste.
  testWidgets('a partial paste keeps the children it does not mention', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'records_students': jsonEncode([
        {'id': 's1', 'student': 'Ali Hassan', 'row': 3, 'seat': 4, 'pair': '', 'front': true},
        {'id': 's2', 'student': 'Mariam Yusuf', 'row': 2, 'seat': 1, 'pair': '', 'front': false},
        {'id': 's3', 'student': 'Omar Khalid', 'pair': 'quiet', 'front': false},
      ]),
      'records': jsonEncode([]),
    });
    final c = await AppController.load();
    final roster = c.rosterStore!;

    await tester.pumpWidget(
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showSeatClassSheet(context, storeId: roster.id),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // One name, written with the spacing a paste out of a document carries.
    await tester.enterText(find.byType(TextField).first, '  omar   khalid ');
    await tester.tap(find.text('Seat them'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final rows = c.extraRecordsOf(roster.id);
    expect(rows.length, 3, reason: 'the two children left out are still there');
    expect(rows.map((r) => r['id']).toSet(), {'s1', 's2', 's3'},
        reason: 'a name written differently is still the same child');
    final ali = rows.firstWhere((r) => r['id'] == 's1');
    expect(ali['row'], 3, reason: 'an unmentioned child keeps the seat they had');
    expect(ali['seat'], 4);
    final omar = rows.firstWhere((r) => r['id'] == 's3');
    expect(omar['row'], isNotNull, reason: 'the pasted child was seated');
    expect(omar['pair'], 'quiet', reason: 'their keep-apart flag came with them');
  });
}
