import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import 'store.dart' show rosterKey;

/// Where a student's photo lives, and the one rule about it.
///
/// A photo is a child's face. It is written into the app's own documents
/// directory under `student_photos` and nowhere else: not to a temporary folder
/// that a share sheet can pick up, not to an export, not to the ad SDK, not to a
/// server. There is no upload path in this class and no network call in it, and
/// the app has no code that reads these files for anything but drawing them.
///
/// The files are numbered and an index maps a roster key to its file. The key is
/// a name folded the way the roster folds it, so a name written in either
/// language finds the same photo. A filename built out of the name itself would
/// collide the day two children share one, and a collision here shows one child
/// another child's face.
class PhotoStore {
  PhotoStore._(this.root);

  /// `<documents>/student_photos`. Nothing is written outside this directory.
  final Directory root;

  static const String folder = 'student_photos';
  static const String _indexName = 'index.json';

  Map<String, String> _index = <String, String>{};

  static Future<PhotoStore> open(Directory documents) async {
    final store = PhotoStore._(Directory(p.join(documents.path, folder)));
    if (!store.root.existsSync()) store.root.createSync(recursive: true);
    store._readIndex();
    return store;
  }

  void _readIndex() {
    final file = File(p.join(root.path, _indexName));
    if (!file.existsSync()) {
      _index = <String, String>{};
      return;
    }
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      _index = <String, String>{
        for (final e in (decoded as Map<String, dynamic>).entries)
          e.key: '${e.value}',
      };
    } catch (_) {
      // A corrupt index is not a reason to lose the photos: they are still on
      // disk and a teacher can re-import. Starting empty writes no file.
      _index = <String, String>{};
    }
  }

  void _writeIndex() {
    final file = File(p.join(root.path, _indexName));
    file.writeAsStringSync(jsonEncode(_index));
  }

  /// How many photos are held.
  int get count => _index.length;

  /// The photo for [name], or null when there is none.
  File? fileFor(String name) {
    final entry = _index[rosterKey(name)];
    if (entry == null) return null;
    final file = File(p.join(root.path, entry));
    return file.existsSync() ? file : null;
  }

  bool has(String name) => fileFor(name) != null;

  /// Writes [bytes] as [name]'s photo and returns the file.
  ///
  /// The caller has already resized the image; this only stores it. Replacing a
  /// photo keeps the old file until the new one is written, so a failed import
  /// leaves the previous face in place rather than none.
  ///
  /// The write is synchronous on purpose. The file is a 512 px face, and an
  /// awaited dart:io write never completes inside a widget test, whose clock is
  /// fake: the capture screen's own test tapped "Take photo", the write was
  /// scheduled, and the store was still empty when the frame settled - the flow
  /// looked broken when the test harness was what could not finish it.
  Future<File> import(String name, List<int> bytes, {String extension = 'jpg'}) async {
    final key = rosterKey(name);
    final previous = _index[key];
    var n = 1;
    while (File(p.join(root.path, 'p$n.$extension')).existsSync()) {
      n++;
    }
    final file = File(p.join(root.path, 'p$n.$extension'));
    file.writeAsBytesSync(bytes, flush: true);
    _index[key] = 'p$n.$extension';
    _writeIndex();
    if (previous != null) {
      final old = File(p.join(root.path, previous));
      if (old.existsSync()) old.deleteSync();
    }
    return file;
  }

  /// Removes [name]'s photo. Called when a student leaves the roster.
  Future<void> remove(String name) async {
    final key = rosterKey(name);
    final entry = _index.remove(key);
    if (entry == null) return;
    final file = File(p.join(root.path, entry));
    if (file.existsSync()) file.deleteSync();
    _writeIndex();
  }

  /// Drops every photo whose student is no longer on the roster, and returns how
  /// many were deleted. Run on boot and after the roster changes: a photo of a
  /// child who left the class is a photo nobody needs.
  Future<int> prune(Iterable<String> rosterNames) async {
    final keep = <String>{for (final name in rosterNames) rosterKey(name)};
    final gone = <String>[
      for (final key in _index.keys)
        if (!keep.contains(key)) key,
    ];
    for (final key in gone) {
      final file = File(p.join(root.path, _index[key]!));
      if (file.existsSync()) file.deleteSync();
      _index.remove(key);
    }
    if (gone.isNotEmpty) _writeIndex();
    return gone.length;
  }

  /// Deletes every photo and the index. This is what clearing the app's data
  /// means for a face.
  Future<void> clear() async {
    if (root.existsSync()) {
      for (final entity in root.listSync()) {
        if (entity is File) entity.deleteSync();
      }
    }
    _index = <String, String>{};
  }
}
