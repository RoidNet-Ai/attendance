// The export surface the merged Teacher Kit has: the data card in Settings,
// with real records on the screen so the example banner is not in the shot.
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
import 'package:attendance/ui/settings_page.dart';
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

Future<AppController> _boot({required bool arabic}) async {
  // Seeded flag set and real rows written below: the screen is the user's own
  // register, so no example banner sits over the export.
  SharedPreferences.setMockInitialValues({
    if (arabic) 'language': 'ar',
    'examples_seeded': true,
  });
  final controller = await AppController.load();
  final now = clock.now();
  String iso(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';
  await controller.replaceAll([
    for (var i = 0; i < 6; i++)
      {
        'id': 'r$i',
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
        'student': ['Layla Hassan', 'Omar Faruq', 'Nour Adel', 'Yusuf Karim', 'Hana Saad', 'Ali Rami'][i],
        'class': 'Grade 7B',
        'date': iso(DateTime(now.year, now.month, now.day - i)),
        'status': i == 2 ? 'absent' : 'present',
        'minutesLate': i == 1 ? 10 : 0,
      },
  ]);
  return controller;
}

void _size(WidgetTester tester) {
  tester.view.physicalSize = const Size(1170, 4800);
  tester.view.devicePixelRatio = 3.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  // The captures carry the day they were taken, so the day is pinned here. A
  // golden that prints today's date is green only until midnight, and one that
  // is green because the date happened not to move between two runs is not a
  // golden at all.
  setUp(() => clock.debugPinNow(DateTime(2026, 12, 22)));
  tearDown(() => clock.debugPinNow(null));
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('the export surface with real records', (tester) async {
    debugDisableShadows = false;
    final controller = await _boot(arabic: true);
    _size(tester);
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
            home: const Scaffold(body: SettingsPage()),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final card = find.text(controller.strings.t('dataTitle'));
    await tester.scrollUntilVisible(card, 240, scrollable: find.byType(Scrollable).first);
    await tester.pump();
    expect(find.text(controller.strings.t('exportCsv')), findsWidgets,
        reason: 'the export buttons are in the shot');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/export_surface_ar.png'));
    debugDisableShadows = true;
  });
}
