import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/store.dart';
import 'package:attendance/ui/widgets.dart';

/// The first line of the first screen answers one question: what is on today
/// and how long does it run. It reads the lessons store, because the register's
/// own number is minutes late - reading it there once printed seven attendance
/// lines and seven minutes of lateness as "7 lessons - 7 minutes".
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  String today() => isoDate(DateTime.now());

  Future<AppController> boot({
    required List<Map<String, dynamic>> lessons,
    required List<Map<String, dynamic>> register,
  }) async {
    SharedPreferences.setMockInitialValues({
      'records': jsonEncode(register),
      'records_lessons': jsonEncode(lessons),
      'extra_seeded_lessons': true,
      'extra_seeded_students': true,
      'extra_seeded_criteria': true,
      'examples_seeded': true,
      'roster_migrated': true,
    });
    return AppController.load();
  }

  testWidgets('today counts lessons and their minutes, not minutes late', (
    tester,
  ) async {
    final lessons = [
      {'id': 'l1', 'topic': 'Fractions', 'klass': '5A', 'minutes': 45, 'date': today()},
      {'id': 'l2', 'topic': 'Photosynthesis', 'klass': '8B', 'minutes': 50, 'date': today()},
    ];
    final register = [
      {'id': 'r1', 'student': 'Ali', 'class': '5A', 'date': today(), 'status': 'late', 'minutesLate': 7},
      {'id': 'r2', 'student': 'Mariam', 'class': '5A', 'date': today(), 'status': 'present', 'minutesLate': 0},
    ];
    final controller = await boot(lessons: lessons, register: register);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: TodayLine(controller: controller))),
    );
    await tester.pump();
    final text = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');
    expect(text, contains('2 lessons'));
    expect(text, contains('95 minutes'));
    expect(text, isNot(contains('7 minutes')));
    expect(text, isNot(contains('1 lesson')));
  });

  testWidgets('an empty day says nothing is on', (tester) async {
    final controller = await boot(lessons: const [], register: const []);
    await tester.pumpWidget(
      MaterialApp(home: Scaffold(body: TodayLine(controller: controller))),
    );
    await tester.pump();
    final text = tester
        .widgetList<Text>(find.byType(Text))
        .map((t) => t.data ?? '')
        .join(' ');
    expect(text, contains('Nothing on today'));
  });
}
