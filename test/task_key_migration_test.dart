import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/store.dart';

/// Checklist progress is stored by key, in one map under the preference
/// "tasks". Before the key carried its chapter, every entry in the library used
/// the same local ids ("t1", "t2"), so a saved map from that build holds two
/// keys that mean "the first step of every entry". An update must not empty
/// that checklist and must not leave the orphaned keys behind, so the first
/// launch after the update rewrites them: each old key becomes every step that
/// shares its local id - which is exactly what the user saw ticked - and the old
/// key is dropped.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a checklist saved under the old keys survives the update', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'tasks': jsonEncode({'t1': true, 't2': false}),
    });
    final c = await AppController.load();

    // Every step whose local id was "t1" is now ticked, under its own key.
    final t1Steps = <String>[
      for (final chapter in c.content.chapters)
        for (final item in chapter.items)
          for (final task in item.tasks)
            if (task.id.split('/').last == 't1') task.id,
    ];
    expect(t1Steps, isNotEmpty);
    for (final id in t1Steps) {
      expect(c.taskDone(id), isTrue, reason: '$id was ticked before the update');
    }

    // The old key is gone, so it cannot inflate the counter.
    expect(c.taskDone('t1'), isFalse);
    expect(c.totalDone, t1Steps.length);
    expect(c.totalDone, lessThanOrEqualTo(c.content.taskCount));

    // And the migration happens once, not on every launch.
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('tasks_v2'), isTrue);
    final saved = jsonDecode(prefs.getString('tasks')!) as Map<String, dynamic>;
    expect(saved.containsKey('t1'), isFalse);
    expect(saved.keys.every((k) => k.contains('/')), isTrue);
  });

  testWidgets('a fresh install starts with an empty checklist', (tester) async {
    SharedPreferences.setMockInitialValues({'examples_seeded': true});
    final c = await AppController.load();
    expect(c.totalDone, 0);
    expect(c.content.taskCount, greaterThan(0));
  });
}
