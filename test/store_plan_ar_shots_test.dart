// The same tab in Arabic, its own file and its own golden.
// ignore_for_file: unused_element, unused_import
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/core/theme.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/plan_page.dart';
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

void main() {
  // The captures carry the day they were taken, so the day is pinned here. A
  // golden that reads the wall clock fails on the first run after midnight, and
  // a suite that goes red every night stops meaning "look at this".
  setUp(() => clock.debugPinNow(DateTime(2026, 12, 22)));
  tearDown(() => clock.debugPinNow(null));
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('the plan tab in Arabic', (tester) async {
    debugDisableShadows = false;
    SharedPreferences.setMockInitialValues({'language': 'ar'});
    final controller = await AppController.load();
    tester.view.physicalSize = const Size(1170, 4800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      AppScope(
        controller: controller,
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) => MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.build(controller.spec, Brightness.light, arabic: true),
            locale: const Locale('ar'),
            supportedLocales: const [Locale('en'), Locale('ar')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: const PlanPage(),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/plan_ar.png'));
    debugDisableShadows = true;
  });
}
