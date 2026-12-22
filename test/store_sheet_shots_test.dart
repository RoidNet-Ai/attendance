// Captures for the two tools a merged app adds. The spec's own examples seed
// both stores, so these images show what a teacher sees on a first run.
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
import 'package:attendance/ui/rubric_page.dart';
import 'package:attendance/ui/roster_leave.dart';
import 'package:attendance/ui/seating_page.dart';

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

Future<AppController> _boot({bool arabic = false}) async {
  SharedPreferences.setMockInitialValues({if (arabic) 'language': 'ar'});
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
  setUpAll(() async {
    await _loadFonts();
  });

  // The child's sheet, which is where the participation and behaviour counters
  // live. It is a modal over the chart, so the capture opens it the way a
  // teacher does - by tapping the seat - rather than pumping the sheet alone.
  for (final arabic in [false, true]) {
    testWidgets('the child sheet, ${arabic ? 'ar' : 'en'}', (tester) async {
      debugDisableShadows = false;
      final controller = await _boot(arabic: arabic);
      _size(tester);
      await _page(tester, controller, const SeatingPage());
      final seat = find.text(arabic ? 'علي' : 'Ali');
      expect(seat, findsWidgets, reason: 'the seeded roster should seat Ali');
      await tester.tap(seat.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await expectLater(
          find.byType(MaterialApp),
          matchesGoldenFile('goldens/sheet${arabic ? '_ar' : ''}.png'));
      debugDisableShadows = true;
    });
  }
}
