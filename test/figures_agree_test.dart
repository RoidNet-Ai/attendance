import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/seating_page.dart';
import 'package:attendance/ui/widgets.dart';

// The seating screen counts its figures in one place and the home screen's tool
// strip counts the same class in another, so the two can disagree without
// either being obviously wrong - which is how the strip came to say "8 in their
// seats" over a room with fewer seats than names. These tests hand both screens
// the same class and read the numbers they print.
//
// The class: seven names, five of them in a seat, two with no seat at all; two
// children need the front row and one of those is in row 3; one keep-apart pair
// sits side by side in row 3; one child sits in row 5.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final roster = [
    {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1, 'front': true},
    {'id': 's2', 'student': 'ب', 'row': 3, 'seat': 1, 'front': true},
    {'id': 's3', 'student': 'ج', 'row': 3, 'seat': 2, 'pair': 'هادئ'},
    {'id': 's4', 'student': 'د', 'row': 3, 'seat': 3, 'pair': 'هادئ'},
    {'id': 's5', 'student': 'ه', 'row': 5, 'seat': 1},
    {'id': 's6', 'student': 'و', 'row': 0, 'seat': 0},
    // A row far down with no seat: not a child sitting past row four, and the
    // figure used to count it as one.
    {'id': 's7', 'student': 'ز', 'row': 6, 'seat': 0},
  ];

  Future<AppController> load() async {
    SharedPreferences.setMockInitialValues({
      'language': 'ar',
      'examples_seeded': true,
      'roster_migrated': true,
      'extra_seeded_students': true,
      'records_students': jsonEncode(roster),
      'records': jsonEncode([]),
    });
    return AppController.load();
  }

  Future<void> pump(WidgetTester tester, Widget child) async {
    tester.view.physicalSize = const Size(1170, 6000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(child);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
  }

  List<String> texts(WidgetTester tester) => [
        for (final w in tester.widgetList<Text>(find.byType(Text))) w.data ?? '',
      ];

  testWidgets('the seating tiles count the class they are over', (tester) async {
    final c = await load();
    await pump(
      tester,
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(home: const SeatingPage()),
        ),
      ),
    );
    final t = texts(tester);
    int valueAbove(String label) => int.parse(t[t.indexOf(label) - 1]);
    expect(valueAbove('في مقاعدهم'), 5, reason: 'six names, five seats');
    // Two warnings take the dual, not the plural: the label under the figure
    // used to read "تحذيرات" for every count above one.
    expect(valueAbove('تحذيران'), 2,
        reason: 'one child in the wrong row, one pair sitting together');
    expect(valueAbove('بعد الصف الرابع'), 1, reason: 'one child in row 5');
  });

  testWidgets('the lines under the tiles agree with the tiles',
      (tester) async {
    final c = await load();
    await pump(
      tester,
      AppScope(
        controller: c,
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) => MaterialApp(home: const SeatingPage()),
        ),
      ),
    );
    expect(find.textContaining('منها 5 مشغولة'), findsOneWidget);
    expect(find.textContaining('ثنائي واحد مسجّل، مخالفة واحدة'), findsOneWidget);
    expect(
        find.textContaining('اثنان من 5 بحاجة إلى الصف الأول، وواحد من 5 في غير موضعه'),
        findsOneWidget);
    expect(find.textContaining('البعد عن السبورة: واحد من 5 بعد الصف الرابع'),
        findsOneWidget);
  });

  testWidgets('the home strip prints the same class the seating screen does',
      (tester) async {
    final c = await load();
    await pump(
      tester,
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
    expect(find.textContaining('5 في مقاعدهم · تحذيران'), findsOneWidget,
        reason: 'the strip and the seating screen must not disagree');
    expect(find.textContaining('6 في مقاعدهم'), findsNothing,
        reason: 'six names is not six seated children');
  });
}
