import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/widgets.dart';

// The tool strip sits on the home screen and prints one figure per tool. Its
// own comment says the numbers come from the same rows the tool's screen shows,
// so it can never claim something that screen contradicts. These are the two
// ways it did: it called a name on the roster a seated child, and it counted a
// pair sitting together once for each member of the pair.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpStrip(
    WidgetTester tester,
    List<Map<String, dynamic>> roster, {
    String language = 'ar',
  }) async {
    SharedPreferences.setMockInitialValues({
      'language': language,
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'records_students': jsonEncode(roster),
      'records': jsonEncode([]),
    });
    final c = await AppController.load();
    tester.view.physicalSize = const Size(1170, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(
            home: Scaffold(body: ToolStrip(controller: c)),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  testWidgets('a name with no seat is not a child in a seat', (tester) async {
    await pumpStrip(tester, [
      {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1},
      {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 2},
      {'id': 's3', 'student': 'ج', 'row': 0, 'seat': 0},
    ]);
    expect(find.textContaining('اثنان في مقعديهما'), findsOneWidget,
        reason: 'three names, two seats - and two takes the dual');
    expect(find.textContaining('3 في مقاعدهم'), findsNothing);
  });

  testWidgets('one pair sitting together is one warning, not two',
      (tester) async {
    await pumpStrip(tester, [
      {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1, 'pair': 'هادئ'},
      {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 2, 'pair': 'هادئ'},
    ]);
    expect(find.textContaining('اثنان في مقعديهما · تحذير واحد'), findsOneWidget,
        reason: 'the pair is one thing to fix, counted once');
    expect(find.textContaining('2 تحذيرات'), findsNothing);
  });

  testWidgets('an empty roster says nobody rather than a numbered zero',
      (tester) async {
    await pumpStrip(tester, []);
    expect(find.textContaining('لا أحد'), findsOneWidget);
    expect(find.textContaining('0 في مقاعدهم'), findsNothing);
  });

  testWidgets('the English strip counts the same way', (tester) async {
    await pumpStrip(tester, [
      {'id': 's1', 'student': 'A', 'row': 1, 'seat': 1, 'pair': 'quiet'},
      {'id': 's2', 'student': 'B', 'row': 1, 'seat': 2, 'pair': 'quiet'},
      {'id': 's3', 'student': 'C', 'row': 0, 'seat': 0},
    ], language: 'en');
    expect(find.textContaining('2 seated · 1 warning'), findsOneWidget);
  });
}
