import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/seat_class.dart';

// A class list out of a document: numbered lines, bullets, Arabic-Indic digits,
// a name pasted twice, and a name already on the roster.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('a pasted list is read into names', () {
    final names = parseNames(
      '1. Ali Hassan\n'
      '• Mariam Yusuf\n'
      '\u0662\u0669) Omar Khalid\n'
      'ali hassan\n'
      '\n'
      '   Sara   Idris   \n',
    );
    expect(names, ['Ali Hassan', 'Mariam Yusuf', 'Omar Khalid', 'Sara Idris'],
        reason: 'markers out, spacing collapsed, the repeat kept once');
  });

  testWidgets('add names appends, skips the ones already there', (tester) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'records_students': jsonEncode([
        {'id': 's1', 'student': 'Ali Hassan', 'row': 1, 'seat': 1, 'pair': '', 'front': true},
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
                  onPressed: () => showAddNamesSheet(context, storeId: roster.id),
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
      'Ali Hassan\nMariam Yusuf\nOmar Khalid',
    );
    await tester.pump();
    expect(find.text('Add 2'), findsOneWidget,
        reason: 'the button carries how many names will be added');
    expect(find.textContaining('already on the list'), findsWidgets,
        reason: 'the preview says what will happen before it happens');

    await tester.tap(find.text('Add 2'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final names = c.rosterNames;
    expect(names.length, 3, reason: 'one child was already there');
    expect(names, containsAll(<String>['Ali Hassan', 'Mariam Yusuf', 'Omar Khalid']));
    expect(names.where((n) => n == 'Ali Hassan').length, 1);
    final ali = c.extraRecordsOf(roster.id).firstWhere((r) => r['student'] == 'Ali Hassan');
    expect(ali['row'], 1, reason: 'adding names does not move anyone already seated');
    expect(ali['seat'], 1);
  });
}
