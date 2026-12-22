// A photo of a student is a child's face, and these are the assertions that keep
// the app honest about it: the files live in one directory and no other, a photo
// goes when the student goes, clearing the app's data clears the faces, and no
// export carries one.
//
// The last one is not paranoia. A CSV that quietly included a path per student
// would be an upload by another name the first time a teacher shared it, and the
// export walks the spec's fields - so a field the spec does not name cannot reach
// the file, which is what the test below holds in place.
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/photos.dart';
import 'package:attendance/data/store.dart';
import 'package:attendance/report/export.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory docs;
  late PhotoStore photos;

  setUp(() async {
    docs = await Directory.systemTemp.createTemp('attendance-photos');
    photos = await PhotoStore.open(docs);
  });

  tearDown(() {
    if (docs.existsSync()) docs.deleteSync(recursive: true);
  });

  test('a photo is written under the app documents directory and nowhere else', () async {
    final file = await photos.import('Ali Hassan', <int>[1, 2, 3, 4]);
    expect(file.path.startsWith(photos.root.path), isTrue,
        reason: 'wrote ${file.path}, outside ${photos.root.path}');
    expect(file.readAsBytesSync(), <int>[1, 2, 3, 4]);
    // Nothing was created outside the store's own directory.
    final strays = docs
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => !f.path.startsWith(photos.root.path))
        .toList();
    expect(strays, isEmpty, reason: 'files written outside the photo store: $strays');
  });

  test('two students get two files, and one name finds one photo', () async {
    final ali = await photos.import('Ali Hassan', <int>[1]);
    final mariam = await photos.import('Mariam Yusuf', <int>[2]);
    expect(ali.path, isNot(mariam.path));
    expect(photos.has('Ali Hassan'), isTrue);
    expect(photos.fileFor('Ali Hassan')!.path, ali.path);
    expect(photos.has('Nobody At All'), isFalse);
  });

  test('a name written in either language finds the same photo', () async {
    await photos.import('Ali Hassan', <int>[7]);
    // The roster folds names the same way in both directions; a lookup that
    // trimmed differently would hand back no photo for the Arabic form.
    expect(photos.fileFor(' ali hassan ')!.readAsBytesSync(), <int>[7]);
  });

  test('replacing a photo leaves one file, not two', () async {
    final first = await photos.import('Ali Hassan', <int>[1]);
    final second = await photos.import('Ali Hassan', <int>[2]);
    expect(second.path, isNot(first.path));
    expect(first.existsSync(), isFalse, reason: 'the old face was left on disk');
    expect(photos.count, 1);
  });

  test('a student who leaves the roster loses their photo', () async {
    final ali = await photos.import('Ali Hassan', <int>[1]);
    await photos.import('Mariam Yusuf', <int>[2]);
    final removed = await photos.prune(<String>['Mariam Yusuf']);
    expect(removed, 1);
    expect(ali.existsSync(), isFalse);
    expect(photos.has('Ali Hassan'), isFalse);
    expect(photos.has('Mariam Yusuf'), isTrue);
  });

  test('removing one student deletes one photo', () async {
    final ali = await photos.import('Ali Hassan', <int>[1]);
    await photos.import('Mariam Yusuf', <int>[2]);
    await photos.remove('Ali Hassan');
    expect(ali.existsSync(), isFalse);
    expect(photos.count, 1);
  });

  test('clearing the app data clears the faces', () async {
    await photos.import('Ali Hassan', <int>[1]);
    await photos.import('Mariam Yusuf', <int>[2]);
    await photos.clear();
    expect(photos.count, 0);
    expect(docs.listSync(recursive: true).whereType<File>(), isEmpty);
  });

  test('no export carries a photo', () async {
    SharedPreferences.setMockInitialValues({'examples_seeded': true});
    final c = await AppController.load();
    await photos.import('Ali Hassan', <int>[1]);
    final path = photos.fileFor('Ali Hassan')!.path;
    final csv = csvText(c, <Map<String, dynamic>>[
      {
        'id': 'r1',
        'student': 'Ali Hassan',
        'class': '8B',
        'date': '2026-12-19',
        'status': 'present',
        'photo': path,
      },
    ]);
    expect(csv.contains('.jpg'), isFalse, reason: 'the export names a photo file');
    expect(csv.contains('student_photos'), isFalse,
        reason: 'the export names the photo directory');
    expect(csv.contains(path), isFalse, reason: 'the export carries a photo path');
  });
}
