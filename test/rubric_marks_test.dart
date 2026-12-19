import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/rubric_page.dart';

/// A mark that cannot be attached to a child is a number on a screen nobody can
/// hand back. The rubric marks one student at a time from the class list the
/// register and the seating already share, and every save writes that student's
/// own copy.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<AppController> boot() async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'extra_seeded_lessons': true,
      'extra_seeded_marks': true,
      'records_students': jsonEncode([
        {'id': 's1', 'student': 'Ali Hassan'},
        {'id': 's2', 'student': 'Mariam Yusuf'},
      ]),
      'records_criteria': jsonEncode([
        {'id': 'c1', 'criterion': 'Thesis and argument', 'weight': 30, 'level': 4},
        {'id': 'c2', 'criterion': 'Use of evidence', 'weight': 70, 'level': 3},
      ]),
      'records_marks': jsonEncode([]),
      'records': jsonEncode([]),
    });
    return AppController.load();
  }

  Future<void> pumpPage(WidgetTester tester, AppController c) async {
    tester.view.physicalSize = const Size(1170, 4800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(home: const RubricPage()),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  testWidgets('a mark is saved against the student it belongs to', (
    tester,
  ) async {
    final c = await boot();
    await pumpPage(tester, c);

    // 4x30 + 3x70 = 330 of 400, and the first name on the list owns it.
    expect(find.text('for Ali Hassan'), findsOneWidget);
    await tester.tap(find.text('Save the mark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final marks = c.extraRecordsOf('marks');
    expect(marks.length, 1);
    expect(marks.single['student'], 'Ali Hassan');
    expect(marks.single['score'], 330);
    expect(marks.single['outOf'], 400);
    expect(marks.single['levels'], '4,3');

    // The same button now says update for today, and the class list shows the
    // mark against the child.
    expect(find.text("Update today's mark"), findsOneWidget);
    expect(find.text('330 / 400'), findsWidgets);
  });

  testWidgets('two students with the same name get a mark each', (tester) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'extra_seeded_lessons': true,
      'extra_seeded_marks': true,
      'records_students': jsonEncode([
        {'id': 's1', 'student': 'Mohammed Ali'},
        {'id': 's2', 'student': 'Mohammed Ali'},
      ]),
      'records_criteria': jsonEncode([
        {'id': 'c1', 'criterion': 'Thesis', 'weight': 100, 'level': 4},
      ]),
      'records_marks': jsonEncode([]),
      'records': jsonEncode([]),
    });
    final c = await AppController.load();
    await pumpPage(tester, c);

    // Mark the first Mohammed, then the second at a different level.
    await tester.tap(find.text('Save the mark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('1').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(DropdownButton<String>));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Mohammed Ali').last);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Save the mark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final marks = c.extraRecordsOf('marks');
    expect(marks.length, 2, reason: 'one mark per child, not one per name');
    expect(marks.map((m) => m['studentId']).toSet(), {'s1', 's2'});
  });

  testWidgets('the second student gets their own mark, not the first one', (
    tester,
  ) async {
    final c = await boot();
    await pumpPage(tester, c);
    await tester.tap(find.text('Save the mark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // Mark the second student at a different level.
    await tester.tap(find.text('Mariam Yusuf'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('1').first); // the first criterion drops to 1
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Save the mark'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    final marks = c.extraRecordsOf('marks');
    expect(marks.length, 2);
    final ali = marks.firstWhere((m) => m['student'] == 'Ali Hassan');
    final mariam = marks.firstWhere((m) => m['student'] == 'Mariam Yusuf');
    expect(ali['score'], 330);
    expect(mariam['score'], 240); // 1x30 + 3x70
  });
}
