import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/seating_page.dart';

// The room line is a sentence with four numbers in it and an "=", and the grid
// above it is drawn from the same two numbers. When the chart changed width the
// sentence was one place that could have gone on saying the old width, so these
// tests read the sentence the screen actually prints against the room the
// roster describes, at three shapes including the one that used to read wrong.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpRoom(
    WidgetTester tester,
    List<Map<String, dynamic>> roster,
  ) async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'records_students': jsonEncode(roster),
      'records': jsonEncode([]),
    });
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
  }

  testWidgets('three rows of three read as nine, and five of them taken',
      (tester) async {
    await pumpRoom(tester, [
      {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1},
      {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 2},
      {'id': 's3', 'student': 'ج', 'row': 2, 'seat': 1},
      {'id': 's4', 'student': 'د', 'row': 2, 'seat': 3},
      {'id': 's5', 'student': 'ه', 'row': 3, 'seat': 1},
    ]);
    expect(
        find.textContaining('3 صفوف، في كل صف 3 مقاعد، والمجموع 9 مقاعد'),
        findsOneWidget);
    expect(find.textContaining('منها 5 مشغولة'), findsOneWidget);
  });

  testWidgets('the line follows the room, not a remembered width',
      (tester) async {
    await pumpRoom(tester, [
      {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1},
      {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 4},
      {'id': 's3', 'student': 'ج', 'row': 2, 'seat': 2},
    ]);
    expect(
        find.textContaining('صفان، في كل صف 4 مقاعد، والمجموع 8 مقاعد'),
        findsOneWidget);
    expect(find.textContaining('منها 3 مشغولة'), findsOneWidget);
  });

  testWidgets('one row is one row, not one rows', (tester) async {
    await pumpRoom(tester, [
      {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1},
      {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 2},
    ]);
    expect(
        find.textContaining(
            'صف واحد، في كل صف مقعدان، والمجموع مقعدان'),
        findsOneWidget,
        reason: 'a dual, not "1 صفوف"');
    expect(find.textContaining('منها اثنان مشغولان'), findsOneWidget);
  });

  testWidgets('an empty room still says something true', (tester) async {
    await pumpRoom(tester, []);
    expect(
        find.textContaining(
            'صف واحد، في كل صف مقعد واحد، والمجموع مقعد واحد'),
        findsOneWidget,
        reason: 'a room with nothing in it is drawn as one row of one');
  });
}
