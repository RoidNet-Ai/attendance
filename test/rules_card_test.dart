import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/seating_page.dart';

// The rules card is three counts against a population, and each one has a form
// its number asks for. These are the sentences written down before the card was
// read at these shapes: two children needing the front and both in it, one
// needing it and sitting in the wrong row, nobody needing it, one keep-apart
// pair, two pairs, nobody beyond row four, three beyond it.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> pumpRoom(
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
    // The card sits below the grid, and a ListView only builds what is on
    // screen: a surface tall enough for the whole page is what makes these
    // lines exist to be read.
    tester.view.physicalSize = const Size(1170, 6000);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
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

  // Eight seated: two need the front and are in it, one keep-apart pair sits
  // together, nobody is beyond row four.
  final roomOk = [
    {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1, 'front': true},
    {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 2, 'front': true},
    {'id': 's3', 'student': 'ج', 'row': 2, 'seat': 1, 'pair': 'هادئ'},
    {'id': 's4', 'student': 'د', 'row': 2, 'seat': 2, 'pair': 'هادئ'},
    {'id': 's5', 'student': 'ه', 'row': 3, 'seat': 1},
    {'id': 's6', 'student': 'و', 'row': 3, 'seat': 2},
    {'id': 's7', 'student': 'ز', 'row': 3, 'seat': 3},
    {'id': 's8', 'student': 'ح', 'row': 3, 'seat': 4},
  ];

  // Eight seated: one needs the front and sits in row 4, two pairs are
  // recorded and only one of them sits together, three are beyond row four.
  final roomWrong = [
    {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1},
    {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 2},
    {'id': 's3', 'student': 'ج', 'row': 2, 'seat': 1, 'pair': 'أ'},
    {'id': 's4', 'student': 'د', 'row': 2, 'seat': 2, 'pair': 'أ'},
    {'id': 's5', 'student': 'ه', 'row': 2, 'seat': 3, 'pair': 'ب'},
    {'id': 's6', 'student': 'و', 'row': 3, 'seat': 1, 'pair': 'ب'},
    {'id': 's7', 'student': 'ز', 'row': 5, 'seat': 1, 'front': true},
    {'id': 's8', 'student': 'ح', 'row': 5, 'seat': 2},
    {'id': 's9', 'student': 'ط', 'row': 6, 'seat': 1},
  ];

  testWidgets('two in the front, both in it, one pair sitting together',
      (tester) async {
    await pumpRoom(tester, roomOk);
    expect(find.textContaining('التفريق: ثنائي واحد مسجّل، مخالفة واحدة'),
        findsOneWidget);
    expect(
        find.textContaining(
            'المقدمة: اثنان من 8 بحاجة إلى الصف الأول، ولا أحد في غير موضعه'),
        findsOneWidget);
    expect(find.textContaining('البعد عن السبورة: لا أحد بعد الصف الرابع'),
        findsOneWidget);
  });

  testWidgets('one in the wrong row, two pairs, three beyond row four',
      (tester) async {
    await pumpRoom(tester, roomWrong);
    expect(find.textContaining('التفريق: ثنائيان مسجّلان، مخالفة واحدة'),
        findsOneWidget);
    expect(
        find.textContaining(
            'المقدمة: واحد من 9 بحاجة إلى الصف الأول، وواحد من 9 في غير موضعه'),
        findsOneWidget);
    expect(find.textContaining('البعد عن السبورة: 3 من 9 بعد الصف الرابع'),
        findsOneWidget);
  });

  testWidgets('nobody needs the front, nothing recorded', (tester) async {
    await pumpRoom(tester, [
      {'id': 's1', 'student': 'أ', 'row': 1, 'seat': 1},
      {'id': 's2', 'student': 'ب', 'row': 1, 'seat': 2},
    ]);
    expect(find.textContaining('التفريق: لا ثنائيات مسجّلة'), findsOneWidget);
    expect(find.textContaining('المقدمة: لا أحد بحاجة إلى الصف الأول'),
        findsOneWidget);
  });

  testWidgets('the English card says the same three things', (tester) async {
    await pumpRoom(tester, roomOk, language: 'en');
    expect(find.textContaining('Keep-apart: 1 pair recorded, 1 violation'),
        findsOneWidget);
    expect(find.textContaining('Front row: 2 of 8 need it, all in place'),
        findsOneWidget);
    expect(find.textContaining('Distance from the board: 0 of 8 sit beyond row 4'),
        findsOneWidget);
  });
}
