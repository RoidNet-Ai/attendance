// Captures for the two tabs the store set needs and the tool harness did
// not reach: the register and the plan. They exist so the store screenshots
// show the real screens rather than a redrawn approximation of them.
// Lives beside the wrapper because a rebuild rewrites test/ from the engine.
// ignore_for_file: unused_element, unused_import
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/core/theme.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/home_page.dart';
import 'package:attendance/core/clock.dart' as clock;

Future<void> _loadFonts() async {
  final en = FontLoader('Noto Sans')
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/noto/NotoSans-Bold.ttf'));
  await en.load();
  final ar = FontLoader('Almarai')
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Regular.ttf'))
    ..addFont(rootBundle.load('assets/fonts/almarai/Almarai-Bold.ttf'));
  await ar.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
  await icons.load();
}

// A term in the register, so the capture shows a screen a teacher would use
// rather than the first-run example banner. The names are the roster the seats
// and marks captures already show, so the set reads as one app.
const _seed = [
  {"id": "s1", "student": "Ali Hassan", "class": "Grade 8B", "date": "@today", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s2", "student": "Mariam Yusuf", "class": "Grade 8B", "date": "@today", "status": "late", "minutesLate": 7, "notified": true},
  {"id": "s3", "student": "Omar Khalid", "class": "Grade 8B", "date": "@today", "status": "absent", "minutesLate": 0, "notified": true},
  {"id": "s4", "student": "Layla Nasser", "class": "Grade 8B", "date": "@today", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s5", "student": "Yousef Amin", "class": "Grade 8B", "date": "@today", "status": "excused", "minutesLate": 0, "notified": false},
  {"id": "s6", "student": "Sara Idris", "class": "Grade 8B", "date": "@today", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s7", "student": "Khalid Rashid", "class": "Grade 8B", "date": "@today-1", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s8", "student": "Mariam Yusuf", "class": "Grade 8B", "date": "@today-1", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s9", "student": "Omar Khalid", "class": "Grade 8B", "date": "@today-1", "status": "late", "minutesLate": 12, "notified": true},
  {"id": "s10", "student": "Layla Nasser", "class": "Grade 8B", "date": "@today-1", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s11", "student": "Sara Idris", "class": "Grade 8B", "date": "@today-1", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s12", "student": "Ali Hassan", "class": "Grade 8B", "date": "@today-1", "status": "present", "minutesLate": 0, "notified": false},
  {"id": "s13", "student": "Yousef Amin", "class": "Grade 8B", "date": "@today-1", "status": "absent", "minutesLate": 0, "notified": true},
  {"id": "s14", "student": "Khalid Rashid", "class": "Grade 8B", "date": "@today", "status": "present", "minutesLate": 0, "notified": false},
];

String _iso(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-'
    '${d.month.toString().padLeft(2, '0')}-'
    '${d.day.toString().padLeft(2, '0')}';

/// The seed's "@today" and "@today-1" are placeholders, and the app only
/// resolves those for its own example rows. A seeded record that keeps the
/// literal string has no date: the today line says "Nothing on today" and the
/// week counter says 0 over fourteen rows. They are real dates here.
List<Map<String, dynamic>> _resolveDates(List<Map<String, dynamic>> rows) {
  final now = clock.now();
  final today = DateTime(now.year, now.month, now.day);
  return [
    for (final r in rows)
      {
        ...r,
        'date': switch ('${r['date']}') {
          '@today' => _iso(today),
          '@today-1' => _iso(today.subtract(const Duration(days: 1))),
          final other => other,
        },
      },
  ];
}

Future<AppController> _boot({bool arabic = false}) async {
  SharedPreferences.setMockInitialValues({
    'records': jsonEncode(_resolveDates(_seed)),
    // Set, so the app does not replace the term above with the spec's examples
    // and the first-run banner stays off the captured screen.
    'examples_seeded': true,
    if (arabic) 'language': 'ar',
  });
  return AppController.load();
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 4800);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

Future<void> _page(WidgetTester tester, AppController controller, Widget page) async {
  await tester.pumpWidget(
    AppScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(controller.spec, Brightness.light, arabic: controller.arabic),
          locale: controller.arabic ? const Locale('ar') : const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: page,
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

void main() {
  // The captures carry the day they were taken, so the day is pinned here. A
  // golden that reads the wall clock fails on the first run after midnight, and
  // a suite that goes red every night stops meaning "look at this".
  setUp(() => clock.debugPinNow(DateTime(2026, 12, 22)));
  tearDown(() => clock.debugPinNow(null));
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('the register tab', (tester) async {
    debugDisableShadows = false;
    final controller = await _boot();
    _size(tester);
    await _page(tester, controller, const HomePage());
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/home.png'));
    debugDisableShadows = true;
  });


}
