import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';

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

void main() {
  testWidgets('home screen with the signature surface', (tester) async {
    debugDisableShadows = false;
    await _loadFonts();
    SharedPreferences.setMockInitialValues({'records': jsonEncode(_seed)});
    final controller = await AppController.load();
    tester.view.physicalSize = const Size(1170, 4800);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(RoidApp(controller: controller));
    await tester.pump(const Duration(milliseconds: 400));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/signature.png'));
    await tester.tap(find.text('Export').last);
    await tester.pumpAndSettle(const Duration(milliseconds: 100));
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/export.png'));
    debugDisableShadows = true;
  });
}
