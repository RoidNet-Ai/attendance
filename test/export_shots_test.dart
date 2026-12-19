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
import 'package:attendance/ui/tools_page.dart';
import 'package:attendance/ui/record_editor.dart';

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

const _seed = [
  {
    "id": "1",
    "student": "Ali Hassan",
    "class": "Grade 8B",
    "date": "2026-12-19",
    "status": "present",
    "minutesLate": 0,
    "notified": false
  },
  {
    "id": "2",
    "student": "Mariam Yusuf",
    "class": "Grade 8B",
    "date": "2026-12-19",
    "status": "late",
    "minutesLate": 7,
    "notified": true
  },
  {
    "id": "3",
    "student": "Omar Khalid",
    "class": "Grade 8B",
    "date": "2026-12-19",
    "status": "absent",
    "minutesLate": 0,
    "notified": true
  },
  {
    "id": "4",
    "student": "Layla Nasser",
    "class": "Grade 8B",
    "date": "2026-12-19",
    "status": "present",
    "minutesLate": 0,
    "notified": false
  },
  {
    "id": "5",
    "student": "Yousef Amin",
    "class": "Grade 8B",
    "date": "2026-12-19",
    "status": "excused",
    "minutesLate": 0,
    "notified": false
  },
  {
    "id": "6",
    "student": "Sara Idris",
    "class": "Grade 8B",
    "date": "2026-12-19",
    "status": "present",
    "minutesLate": 0,
    "notified": false
  }
];

Future<AppController> _boot({bool arabic = false}) async {
  SharedPreferences.setMockInitialValues({
    'records': jsonEncode(_seed),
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

Future<void> _shell(WidgetTester tester, AppController controller) async {
  await tester.pumpWidget(RoidApp(controller: controller));
  // Two pumps: the first frame starts any animated appearance (an error line,
  // a fade) and the second lands it. A single pump captures the frame where the
  // new thing is present in the tree but still transparent, which is how a
  // reserved-but-blank error line was mistaken for a defect.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 400));
}

/// A single page in the app's own theme and scope, so a capture does not depend
/// on tapping through an animated shell.
Future<void> _page(WidgetTester tester, AppController controller, Widget page) async {
  await tester.pumpWidget(
    AppScope(
      controller: controller,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.build(
            controller.spec,
            Brightness.light,
            arabic: controller.arabic,
          ),
          locale: controller.arabic ? const Locale('ar') : const Locale('en'),
          supportedLocales: const [Locale('en'), Locale('ar')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          home: Scaffold(body: page),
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

  testWidgets('the export screen and the words it uses', (tester) async {
    debugDisableShadows = false;
    final controller = await _boot();
    _size(tester);
    await _page(tester, controller, const ToolsPage());
    // The words on this screen belong to this app. They were borrowed from
    // seatingplan once and nothing looked, so the capture asserts them too.
    expect(find.text(controller.strings.t('exportTitle')), findsOneWidget);
    expect(find.text(controller.strings.t('exportBody')), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/export_screen.png'),
    );
    debugDisableShadows = true;
  });
}
