import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/report/export.dart';
import 'package:attendance/ui/seating_page.dart';

// A child who leaves is taken off the list, not out of the record. The four
// things a classroom needs from that: the list drops them, the days they were
// in the room keep them, it is not one tap, and there is a way back without
// re-entering anything.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, Object> seeded({
    List<Map<String, dynamic>> roster = const [],
    List<Map<String, dynamic>> register = const [],
  }) =>
      {
        'language': 'ar',
        'examples_seeded': true,
        'roster_migrated': true,
        'extra_seeded_students': true,
        'records_students': jsonEncode(roster),
        'records': jsonEncode(register),
      };

  final roster = [
    {'id': 's1', 'student': 'علي حسن', 'row': 1, 'seat': 1},
    {'id': 's2', 'student': 'مريم يوسف', 'row': 1, 'seat': 2},
    {'id': 's3', 'student': 'عمر خالد', 'row': 2, 'seat': 1},
  ];
  final register = [
    {'id': 'r1', 'student': 'عمر خالد', 'date': '2026-12-01', 'status': 'present'},
    {'id': 'r2', 'student': 'عمر خالد', 'date': '2026-12-02', 'status': 'late'},
    {'id': 'r3', 'student': 'علي حسن', 'date': '2026-12-01', 'status': 'present'},
  ];

  test('taking a child off the list keeps every line they were in', () async {
    SharedPreferences.setMockInitialValues(
        seeded(roster: roster, register: register));
    final c = await AppController.load();
    expect(c.rosterNames, ['علي حسن', 'مريم يوسف', 'عمر خالد']);

    await c.removeFromRoster('عمر خالد');

    expect(c.rosterNames, ['علي حسن', 'مريم يوسف'],
        reason: 'the list a teacher takes attendance on has dropped him');
    expect(c.leftNames, ['عمر خالد']);
    expect(c.records, hasLength(3), reason: 'no line was deleted');
    expect(c.registerLinesFor('عمر خالد'), 2,
        reason: 'his two days are still in the register');
    final row = c.extraRecordsOf('students')
        .firstWhere((r) => '${r['student']}' == 'عمر خالد');
    expect('${row['leftOn']}'.isNotEmpty, isTrue,
        reason: 'the row is still there, with the day he left on it');
    expect(row['row'], 2, reason: 'his seat is kept, not reassigned');
  });

  testWidgets('he is gone from the seating screen and back with one action',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        seeded(roster: roster, register: register));
    final c = await AppController.load();
    await c.removeFromRoster('عمر خالد');

    await tester.pumpWidget(
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(home: const SeatingPage()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('عمر'), findsNothing,
        reason: 'the grid is the class he has, not the class he had');

    await c.restoreToRoster('عمر خالد');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('عمر'), findsOneWidget, reason: 'he is back on the grid');
    expect(c.rosterNames, contains('عمر خالد'));
    expect(c.leftNames, isEmpty);
    expect(c.registerLinesFor('عمر خالد'), 2,
        reason: 'nothing had to be re-entered');
  });

  test('the class record keeps him and says he left', () async {
    SharedPreferences.setMockInitialValues(
        seeded(roster: roster, register: register));
    final c = await AppController.load();
    await c.removeFromRoster('عمر خالد');
    final rows = classRecordRows(c);
    expect(rows, hasLength(3), reason: 'the term included him');
    final his = rows.firstWhere((r) => '${r['name']}'.startsWith('عمر'));
    expect('${his['name']}', 'عمر خالد (غادر)');
    expect(his['present'], '1', reason: 'his days are counted as they were');
    expect(his['late'], '1');
  });

  testWidgets('it is not one tap: the seat opens a card, the card asks',
      (tester) async {
    SharedPreferences.setMockInitialValues(
        seeded(roster: roster, register: register));
    final c = await AppController.load();
    await tester.pumpWidget(
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(home: const SeatingPage()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.text('عمر'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.rosterNames, contains('عمر خالد'),
        reason: 'opening the card changes nothing');
    expect(find.text('أزل من قائمة الصف'), findsOneWidget);

    await tester.tap(find.text('أزل من قائمة الصف'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('إزالة عمر خالد من قائمة الصف؟'), findsOneWidget);
    expect(find.textContaining('سجله يبقى'), findsOneWidget,
        reason: 'the question says what stays behind');

    await tester.tap(find.text('إلغاء'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(c.rosterNames, contains('عمر خالد'),
        reason: 'cancel leaves the list alone');
  });

  testWidgets('the next register does not ask for a child who left',
      (tester) async {
    SharedPreferences.setMockInitialValues(seeded(
      roster: roster,
      register: [
        {'id': 'r1', 'student': 'علي حسن', 'date': '2026-12-02', 'status': 'present'},
        {'id': 'r2', 'student': 'مريم يوسف', 'date': '2026-12-02', 'status': 'present'},
        {'id': 'r3', 'student': 'عمر خالد', 'date': '2026-12-02', 'status': 'present'},
      ],
    ));
    final c = await AppController.load();
    await tester.pumpWidget(RoidApp(controller: c));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('3 غائبين عن السجل'), findsOneWidget,
        reason: 'nobody is on today\'s sheet yet');

    await c.removeFromRoster('عمر خالد');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('غائبان عن السجل'), findsOneWidget,
        reason: 'the sheet in front of her is her class now');

    await c.restoreToRoster('عمر خالد');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.textContaining('3 غائبين عن السجل'), findsOneWidget,
        reason: 'put back, and the sheet asks for him again');
  });

  // The question carries a count, and a count written for two is false for
  // three. Each form the Arabic asks for is checked against the count it
  // describes, so a child with five days never reads "سطران".
  for (final c in [
    (1, 'سطر واحد محفوظ'),
    (2, 'سطران محفوظان'),
    (3, '3 أسطر محفوظة'),
    (5, '5 أسطر محفوظة'),
    (11, '11 سطراً محفوظاً'),
  ]) {
    final (lines, form) = c;
    testWidgets('the question counts $lines register lines, not two',
        (tester) async {
      SharedPreferences.setMockInitialValues(seeded(
        roster: roster,
        register: [
          for (var d = 1; d <= lines; d++)
            {
              'id': 'q$d',
              'student': 'عمر خالد',
              'date': '2026-12-${d.toString().padLeft(2, '0')}',
              'status': 'present',
            },
        ],
      ));
      final app = await AppController.load();
      await tester.pumpWidget(
        AppScope(
          controller: app,
          child: AnimatedBuilder(
            animation: app,
            builder: (context, _) => MaterialApp(home: const SeatingPage()),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      await tester.tap(find.text('عمر'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(find.text('أزل من قائمة الصف'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(app.registerLinesFor('عمر خالد'), lines);
      expect(find.textContaining(form), findsOneWidget,
          reason: 'the count says what it counted, in the form $lines asks for');
      expect(find.textContaining('سطران'), lines == 2 ? findsOneWidget : findsNothing,
          reason: 'the dual is used only when there are two');
      expect(find.textContaining('من القائمة الآن'), findsOneWidget,
          reason: 'he leaves the list now, not after today: the sheet in front '
              'of her drops him at once');
    });
  }
}
