
// Device captures: the app driven on a running emulator, frames taken from the
// device screen rather than from the widget tree.
//
//   flutter drive --driver=test_driver/shots_driver.dart \
//                 --target=integration_test/shots_test.dart -d emulator-5554
//
// The fixture is entered through the app's own editor, not written into prefs:
// eight children added the way a teacher adds them. Every frame is the device's
// own screen, so it carries the status bar a real session carries.
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/app.dart';
import 'package:attendance/data/store.dart';

const _names = [
  'Mariam Yusuf',
  'Ali Hassan',
  'Omar Khalid',
  'Layla Nasser',
  'Hana Farouk',
  'Yousef Amin',
  'Sara Idris',
  'Khalid Rashid',
];

Future<void> _settle(WidgetTester tester, [int ms = 700]) async {
  await tester.pump(const Duration(milliseconds: 120));
  await Future<void>.delayed(Duration(milliseconds: ms));
  await tester.pump();
}


/// Sets the record's status through the editor's own dropdown. Tries each
/// dropdown in turn, because the editor has more than one and their order is
/// the spec's business rather than this harness's. A miss is printed and the
/// run carries on: a frame with the default status is worth more than no frames.
Future<void> _setStatus(WidgetTester tester, String label) async {
  final dropdowns = find.byType(DropdownButtonFormField<String>);
  for (var i = 0; i < dropdowns.evaluate().length; i++) {
    await tester.tap(dropdowns.at(i));
    await _settle(tester, 700);
    final option = find.text(label);
    if (option.evaluate().isNotEmpty) {
      await tester.tap(option.last);
      await _settle(tester, 500);
      return;
    }
    await tester.tapAt(const Offset(10, 10));
    await _settle(tester, 400);
  }
  debugPrint('status "$label" not reachable: no dropdown offered it');
}

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;

  testWidgets('device captures: fixture entered through the editor',
      (tester) async {
    // A fresh install, cleared the way a new phone starts. The intro flag and
    // the language are settings, not fixture data.
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    final controller = await AppController.load();
    await tester.pumpWidget(
        RoidApp(controller: controller, showIntro: true));
    await _settle(tester, 1500);

    // Through the intro the way a person leaves it.
    final skip = find.text(controller.strings.t('introSkip'));
    if (skip.evaluate().isNotEmpty) {
      await tester.tap(skip.first);
      await _settle(tester, 1200);
    }

    final tabs = controller.spec.tabs;
    int tabIndex(String id) {
      final i = tabs.indexWhere((t) => t.id == id);
      return i < 0 ? 0 : i;
    }

    Future<void> openTab(String id) async {
      await tester.tap(find.byType(NavigationDestination).at(tabIndex(id)));
      await _settle(tester, 900);
    }

    // The fixture: eight children, added through the app's own editor. The home
    // tab carries the add button, so this is the same path a teacher takes.
    await openTab('home');
    for (var i = 0; i < _names.length; i++) {
      final name = _names[i];
      await tester.tap(find.byType(FloatingActionButton).first);
      await _settle(tester, 900);
      final fields = find.byType(TextFormField);
      expect(fields, isNotEmpty, reason: 'the editor opens with a name field');
      await tester.enterText(fields.first, name);
      await _settle(tester, 300);
      // A register of eight present is a list; two late and one absent is the
      // app doing its job. Driven here, through the same dropdown a teacher uses.
      if (i == 1 || i == 4) {
        await _setStatus(tester, 'Late');
      } else if (i == 2) {
        await _setStatus(tester, 'Absent');
      }
      final save = find.widgetWithText(FilledButton,
          controller.strings.t('save'));
      expect(save, findsWidgets, reason: 'the editor has a save button');
      await tester.tap(save.first);
      await _settle(tester, 1100);
    }

    // Every tab the set ships, in the order the set ships them, plus the
    // register list the home page opens.
    await openTab('home');
    await binding.takeScreenshot('en_home');
    await _settle(tester, 250);
    final seeAll = find.text(controller.strings.t('homeSeeAll'));
    if (seeAll.evaluate().isNotEmpty) {
      await tester.tap(seeAll.first);
      await _settle(tester, 1100);
      await binding.takeScreenshot('en_records');
      await _settle(tester, 250);
      await tester.pageBack();
      await _settle(tester, 900);
    }
    for (final tab in tabs.skip(1)) {
      await openTab(tab.id);
      await binding.takeScreenshot('en_${tab.id}');
      await _settle(tester, 250);
    }

    // Arabic through the app's own language control, not a prefs write.
    await openTab('settings');
    final arabic = find.text('العربية');
    if (arabic.evaluate().isNotEmpty) {
      await tester.tap(arabic.first);
      await _settle(tester, 1400);
      for (final tab in tabs) {
        await openTab(tab.id);
        await binding.takeScreenshot('ar_${tab.id}');
        await _settle(tester, 250);
      }
    }
  }, timeout: const Timeout(Duration(minutes: 20)));
}
