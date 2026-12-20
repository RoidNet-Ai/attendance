import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/store.dart';

// One child written twice. The roster holds علي and على, or a first name beside
// a full one, and the register holds lines under each spelling. A merge is the
// teacher's decision, so these tests check the three things that decision
// depends on: what the app offers, what moves, and what it refuses to guess.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, Object> seeded({
    List<Map<String, dynamic>> roster = const [],
    List<Map<String, dynamic>> register = const [],
    List<Map<String, dynamic>> marks = const [],
  }) =>
      {
        'examples_seeded': true,
        'roster_migrated': true,
        'extra_seeded_students': true,
        'extra_seeded_marks': true,
        'records_students': jsonEncode(roster),
        'records': jsonEncode(register),
        'records_marks': jsonEncode(marks),
      };

  test('the letters Arabic writes two ways fold to one name', () {
    expect(foldName('علي'), foldName('على'), reason: 'the two ya');
    expect(foldName('أحمد'), foldName('احمد'), reason: 'the hamza alef');
    expect(foldName('فاطمة'), foldName('فاطمه'), reason: 'ta marbuta and ha');
    expect(foldName('  علي   حسن '), foldName('علي حسن'),
        reason: 'spacing and trim');
    expect(foldName('Ali Hassan'), foldName('ali hassan'), reason: 'case');
    expect(foldName('علي'), isNot(foldName('عمر')),
        reason: 'different names must not fold together');
  });

  test('the app offers the pairs it can see and only those', () async {
    SharedPreferences.setMockInitialValues(seeded(roster: [
      {'id': 's1', 'student': 'علي حسن'},
      {'id': 's2', 'student': 'على حسن'},
      {'id': 's3', 'student': 'مريم'},
      {'id': 's4', 'student': 'مريم يوسف'},
      {'id': 's5', 'student': 'عمر خالد'},
    ]));
    final c = await AppController.load();
    final pairs = c.duplicateNames;
    final offered = pairs.map((p) => '${p.a}|${p.b}').toList();
    expect(offered, contains('علي حسن|على حسن'));
    expect(offered, contains('مريم|مريم يوسف'));
    expect(pairs.first.sure, isTrue, reason: 'the folded pair comes first');
    expect(offered.any((p) => p.contains('عمر')), isFalse,
        reason: 'two different children are not a pair');
    expect(c.rosterNames.length, 5, reason: 'offering a pair changes nothing');
  });

  test('a pair the teacher says is two children is not offered again', () async {
    SharedPreferences.setMockInitialValues(seeded(roster: [
      {'id': 's1', 'student': 'مريم'},
      {'id': 's2', 'student': 'مريم يوسف'},
    ]));
    final c = await AppController.load();
    expect(c.duplicateNames, hasLength(1));
    await c.dismissDuplicate(c.duplicateNames.first);
    expect(c.duplicateNames, isEmpty);
    expect(c.rosterNames, hasLength(2), reason: 'a dismissal deletes nobody');
  });

  test('a merge moves the lines, keeps one line a day, and keeps the seat',
      () async {
    SharedPreferences.setMockInitialValues(seeded(
      roster: [
        {'id': 's1', 'student': 'علي حسن', 'row': 0, 'seat': 0},
        {'id': 's2', 'student': 'على حسن', 'row': 2, 'seat': 3, 'front': true},
      ],
      register: [
        {'id': 'r1', 'student': 'على حسن', 'date': '2026-12-01', 'status': 'present'},
        {'id': 'r2', 'student': 'على حسن', 'date': '2026-12-02', 'status': 'late'},
        {'id': 'r3', 'student': 'علي حسن', 'date': '2026-12-02', 'status': 'present'},
        {'id': 'r4', 'student': 'عمر خالد', 'date': '2026-12-01', 'status': 'present'},
      ],
      marks: [
        {'id': 'm1', 'student': 'على حسن', 'date': '2026-12-01', 'score': 18, 'outOf': 20},
      ],
    ));
    final c = await AppController.load();

    final preview = await c.mergeStudents(
        keep: 'علي حسن', drop: 'على حسن', dryRun: true);
    expect(preview['lines'], 2, reason: 'the 1st and the mark line');
    expect(preview['days'], 1, reason: '2026-12-02 has a line under both');
    expect(c.records.length, 4, reason: 'a dry run writes nothing');
    expect(c.rosterNames.length, 2, reason: 'a dry run deletes nothing');

    final done = await c.mergeStudents(keep: 'علي حسن', drop: 'على حسن');
    expect(done['lines'], 2);
    expect(done['days'], 1);

    // The register: one line per day, all under the kept name.
    final mine = c.records.where((r) => '${r['student']}'.contains('حسن')).toList();
    expect(mine.map((r) => '${r['student']}').toSet(), {'علي حسن'},
        reason: 'the dropped spelling is gone from the register');
    expect(mine.map((r) => r['date']).toSet(), {'2026-12-01', '2026-12-02'});
    expect(mine.firstWhere((r) => r['date'] == '2026-12-02')['status'], 'present',
        reason: 'the kept name keeps its own line for a shared day');
    expect(c.records.length, 3, reason: 'the duplicate line and one day');

    // The marks follow the same name.
    expect(c.extraRecordsOf('marks').single['student'], 'علي حسن');

    // The roster: one row, and it is the one with the seat.
    expect(c.rosterNames, ['علي حسن']);
    final row = c.extraRecordsOf('students').single;
    expect(row['row'], 2, reason: 'the merge must not unseat the child');
    expect(row['seat'], 3);
    expect(row['front'], isTrue, reason: 'the front-row need comes with it');
    expect(c.duplicateNames, isEmpty, reason: 'one name left, nothing to offer');
  });

  test('the teacher picks the name that survives', () async {
    SharedPreferences.setMockInitialValues(seeded(
      roster: [
        {'id': 's1', 'student': 'مريم', 'row': 1, 'seat': 1},
        {'id': 's2', 'student': 'مريم يوسف'},
      ],
      register: [
        {'id': 'r1', 'student': 'مريم', 'date': '2026-12-01', 'status': 'present'},
        {'id': 'r2', 'student': 'مريم يوسف', 'date': '2026-12-02', 'status': 'absent'},
      ],
    ));
    final c = await AppController.load();
    await c.mergeStudents(keep: 'مريم يوسف', drop: 'مريم');
    expect(c.rosterNames, ['مريم يوسف']);
    expect(c.records.map((r) => '${r['student']}').toSet(), {'مريم يوسف'});
    expect(c.records, hasLength(2), reason: 'no day had two lines here');
    final row = c.extraRecordsOf('students').single;
    expect(row['seat'], 1, reason: 'the seat came from the name that went away');
  });

  test('a name that looks identical still says which child it is', () async {
    SharedPreferences.setMockInitialValues({
      ...seeded(
        roster: [
          {'id': 's1', 'student': 'علي حسن', 'row': 2, 'seat': 3},
          {'id': 's2', 'student': 'على حسن', 'row': 3, 'seat': 1},
          {'id': 's3', 'student': 'سارة إدريس'},
        ],
        register: [
          {'id': 'r1', 'student': 'سارة إدريس', 'date': '2026-12-01', 'status': 'present'},
          {'id': 'r2', 'student': 'سارة إدريس', 'date': '2026-12-02', 'status': 'late'},
        ],
      ),
      'language': 'ar',
    });
    final c = await AppController.load();
    expect(c.seatNote('علي حسن'), 'الصف 2، المقعد 3');
    expect(c.seatNote('على حسن'), 'الصف 3، المقعد 1',
        reason: 'the two spellings must not read the same seat');
    expect(c.seatNote('سارة إدريس'), 'سطران في السجل',
        reason: 'no seat, so the register tells them apart');
    expect(c.seatNote('عمر خالد'), '', reason: 'not on the roster at all');
  });
}
