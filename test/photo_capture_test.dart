// The one-pass capture: shoot, the next name is already up, skip whoever is away,
// and a review at the end says who is still missing. These are the three things
// that make it one pass rather than thirty trips through a modal, so they are what
// the test holds.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/photos.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/ui/photo_capture_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late PhotoStore photos;
  late AppController c;
  const names = <String>['Ali Hassan', 'Mariam Yusuf', 'Omar Khalid'];

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('attendance-capture');
    photos = await PhotoStore.open(docs);
    SharedPreferences.setMockInitialValues({'examples_seeded': true});
    c = await AppController.load();
  });

  tearDown(() {
    if (docs.existsSync()) docs.deleteSync(recursive: true);
  });

  Future<void> pump(WidgetTester tester, Future<List<int>?> Function(ImageSource) pick) async {
    await tester.pumpWidget(MaterialApp(
      home: PhotoCapturePage(c: c, photos: photos, names: names, pick: pick),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('a photo advances to the next student by itself', (tester) async {
    await pump(tester, (_) async => <int>[1, 2, 3]);
    expect(find.text('Ali Hassan'), findsOneWidget);

    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(photos.has('Ali Hassan'), isTrue, reason: 'the first photo was not stored');
    expect(find.text('Mariam Yusuf'), findsOneWidget,
        reason: 'the screen stayed on the first student');
  });

  testWidgets('backing out of the camera stays on the same student', (tester) async {
    await pump(tester, (_) async => null);
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    expect(find.text('Ali Hassan'), findsOneWidget);
    expect(photos.count, 0);
  });

  testWidgets('skip advances without storing a photo', (tester) async {
    await pump(tester, (_) async => <int>[9]);
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    expect(photos.count, 0);
    expect(find.text('Mariam Yusuf'), findsOneWidget);
  });

  testWidgets('the review names who is missing and goes back to them', (tester) async {
    var shot = 0;
    await pump(tester, (_) async => <int>[++shot]);
    // Photo the first, skip the second, photo the third.
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Take photo'));
    await tester.pumpAndSettle();

    expect(find.text('Who has no photo'), findsOneWidget);
    expect(find.text('Mariam Yusuf'), findsOneWidget);
    expect(find.text('Ali Hassan'), findsNothing,
        reason: 'a student with a photo was listed as missing');

    await tester.tap(find.text('Mariam Yusuf'));
    await tester.pumpAndSettle();
    expect(find.text('Take photo'), findsOneWidget,
        reason: 'tapping a missing student did not open their capture');
  });
}
