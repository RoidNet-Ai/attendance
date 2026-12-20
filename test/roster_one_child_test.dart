import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/seat_class.dart';

/// One child is one child, whichever language the name is written in.
///
/// The app names the seed children twice, once in each language, and the two
/// halves of one row are the same child. A comparison that reads the string
/// finds no match across them, and the cost is a class of eight that reads
/// fourteen: every count on the screen then counts six children twice.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, dynamic> line(String id, String student) => {
        'id': id,
        'createdAt': '2026-12-01T08:00:00.000',
        'updatedAt': '2026-12-01T08:00:00.000',
        'student': student,
        'class': '7B',
        'date': '2026-12-01',
        'status': 'present',
        'minutesLate': 0,
        'reason': '',
        'notified': false,
        'notes': '',
      };

  // The register the teacher already kept, in Arabic, on an English install:
  // the same six children the English roster holds, under the other spelling.
  final arabicRegister = [
    line('r1', 'علي حسن'),
    line('r2', 'مريم يوسف'),
    line('r3', 'عمر خالد'),
    line('r4', 'ليلى ناصر'),
    line('r5', 'يوسف أمين'),
    line('r6', 'سارة إدريس'),
  ];

  testWidgets('a register in the other language does not add the class twice', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'en',
      'examples_seeded': true,
      'records': jsonEncode(arabicRegister),
    });
    final c = await AppController.load();

    expect(c.rosterNames.length, 8,
        reason: 'six of these children were already on the English list');
    final keys = c.rosterNames.map(c.nameKey).toList();
    expect(keys.toSet().length, keys.length, reason: 'no child appears twice');
    for (final r in c.records) {
      expect(c.rosterNames.map(c.nameKey), contains(c.nameKey('${r['student']}')),
          reason: 'every register line names a child the roster holds');
    }
    // The count the screen shows is the count the register earned: one day for
    // the child, not zero under the roster's spelling and one under theirs.
    expect(c.registerLinesFor('Ali Hassan'), 1);
  });

  testWidgets('and it says so, once, instead of merging in silence', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'en',
      'examples_seeded': true,
      'records': jsonEncode(arabicRegister),
    });
    final c = await AppController.load();

    final note = c.rosterNote;
    expect(note, isNotNull, reason: 'a merge the teacher cannot see is the bug');
    expect(note!['bridged'], 6, reason: 'six names recognised across languages');
    expect(note['classSize'], 8);

    await c.dismissRosterNote();
    expect(c.rosterNote, isNull);
  });

  testWidgets('the Arabic app with an English register is one class of eight', (
    tester,
  ) async {
    // The case that found the bug: the register was taken in English, the app
    // is in Arabic, and the roster shows the Arabic half of the same seed. The
    // raw string comparison added the six names again and the class read
    // fourteen where English read eight.
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'examples_seeded': true,
      'records': jsonEncode([
        line('r1', 'Ali Hassan'),
        line('r2', 'Mariam Yusuf'),
        line('r3', 'Omar Khalid'),
        line('r4', 'Layla Nasser'),
        line('r5', 'Yousef Amin'),
        line('r6', 'Sara Idris'),
      ]),
    });
    final c = await AppController.load();

    expect(c.rosterNames.length, 8);
    expect(c.rosterNames, contains('علي حسن'));
    expect(c.rosterNames, isNot(contains('Ali Hassan')),
        reason: 'the Arabic screen shows the Arabic spelling of the child it had');
  });

  testWidgets('a fresh install has nothing to report', (tester) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final c = await AppController.load();
    expect(c.rosterNames.length, 8);
    expect(c.rosterNote, isNull,
        reason: 'the register and the roster named the same children the same way');
  });

  // The same comparison is what a teacher hits when she pastes a list in one
  // language over a roster in the other. This is the sheet's own path, not the
  // migration's, and it used to write the class a second time.
  testWidgets('pasting the list in the other language keeps one row a child', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'en',
      'examples_seeded': true,
      'records': '[]',
    });
    final c = await AppController.load();
    final roster = c.rosterStore!;
    final before = {
      for (final r in c.extraRecordsOf(roster.id)) '${r['student']}': '${r['id']}',
    };
    expect(before.length, 8);
    final beforeIds = before.values.toSet();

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

    await tester.enterText(
      find.byType(TextField).first,
      'علي حسن\nمريم يوسف\nعمر خالد\nليلى ناصر\nيوسف أمين\nسارة إدريس',
    );
    await tester.tap(find.text('Seat them'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    final rows = c.extraRecordsOf(roster.id);
    expect(rows.length, 8, reason: 'six children, six seats, not twelve');
    expect(rows.map((r) => '${r['id']}').toSet(), beforeIds,
        reason: 'every pasted name landed on the row that child already had');
    // The child keeps what the row already knew about them: their front-row
    // need came from the English row and followed the Arabic spelling of the
    // name onto it.
    final ali = rows.firstWhere(
      (r) => c.nameKey('${r['student']}') == c.nameKey('علي حسن'),
    );
    expect('${ali['id']}', before['Ali Hassan']);
    expect(ali['front'], isTrue);
  });

  testWidgets('two rows that are one child are kept and offered, not merged', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'en',
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'records': '[]',
      'records_students': jsonEncode([
        {'id': 's1', 'student': 'Ali Hassan', 'row': 1, 'seat': 2},
        {'id': 's2', 'student': 'علي حسن', 'row': 2, 'seat': 1},
      ]),
    });
    final c = await AppController.load();

    expect(c.rosterNames.length, 2, reason: 'the migration must not delete a row');
    final pairs = c.duplicateNames;
    expect(pairs.length, 1);
    expect(pairs.single.sure, isTrue);
    expect({pairs.single.a, pairs.single.b}, {'Ali Hassan', 'علي حسن'});
  });

  testWidgets('a name the app never learned in both languages is not guessed', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({'language': 'en'});
    final c = await AppController.load();

    expect(c.nameKey('علي حسن'), c.nameKey('Ali Hassan'),
        reason: 'the spec writes these two as one child');
    expect(c.nameKey('عَلِي حَسَن'), c.nameKey('Ali Hassan'));
    expect(c.nameKey('سارة العلي'), isNot(c.nameKey('Sara Alali')),
        reason: 'nothing in the app says these are one child, so it must not decide');
  });
}
