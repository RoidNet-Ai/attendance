import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/store.dart';

/// The checklist migration runs once, behind `tasks_v2`, and rewrites the stored
/// map. This asserts the half that a migration can quietly break: a tick the
/// person makes AFTER the migration must still be there on the next launch.
///
/// A migration that sets its flag before the write path is ready, or that
/// re-expands new keys on a later load, passes the "old ticks survived" test and
/// still loses every new tick. That is the failure this covers.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a tick written after the migration survives a relaunch', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({
      'examples_seeded': true,
      'tasks': jsonEncode({'t1': true, 't2': false}),
    });

    // First launch: the migration runs.
    final first = await AppController.load();
    final migrated = first.totalDone;
    expect(migrated, greaterThan(0), reason: 'the old ticks did not carry over');

    // Tick a step that was not already ticked, through the real write path.
    final target = [
      for (final chapter in first.content.chapters)
        for (final item in chapter.items)
          for (final task in item.tasks)
            if (!first.taskDone(task.id)) task.id,
    ].first;
    await first.toggleTask(target);
    expect(first.taskDone(target), isTrue);
    final afterTick = first.totalDone;
    expect(afterTick, migrated + 1);

    // Second launch: a fresh controller reads the same preferences.
    final second = await AppController.load();
    expect(second.taskDone(target), isTrue,
        reason: 'the tick written after the migration was lost on relaunch');
    expect(second.totalDone, afterTick);

    final prefs = await SharedPreferences.getInstance();
    final saved = jsonDecode(prefs.getString('tasks')!) as Map<String, dynamic>;
    expect(saved[target], isTrue);
    expect(saved.keys.every((k) => k.contains('/')), isTrue,
        reason: 'a key without its chapter came back');
    expect(prefs.getBool('tasks_v2'), isTrue);
  });
}
