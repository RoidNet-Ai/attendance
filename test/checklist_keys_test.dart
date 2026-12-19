import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:attendance/data/store.dart';

/// The library promises a checklist: every entry has its steps, and the home
/// screen counts "{done} of {total} done". That only holds if a step's key is
/// unique across the whole library. Task ids are written per entry ("t1"), so
/// without the entry's place in the key, ticking the first box in one chapter
/// ticked the first box in every chapter and the counter stuck at two.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('every checklist step has its own key', (tester) async {
    SharedPreferences.setMockInitialValues({'examples_seeded': true});
    final c = await AppController.load();
    final keys = <String>[];
    for (final chapter in c.content.chapters) {
      for (final item in chapter.items) {
        for (final task in item.tasks) {
          keys.add(task.id);
        }
      }
    }
    expect(keys.length, c.content.taskCount);
    expect(keys.toSet().length, keys.length, reason: 'two steps share a key');
  });

  testWidgets('ticking one step does not tick another', (tester) async {
    SharedPreferences.setMockInitialValues({'examples_seeded': true});
    final c = await AppController.load();
    final first = c.content.chapters.first.items.first.tasks.first;
    final second = c.content.chapters.first.items[1].tasks.first;
    expect(first.id, isNot(second.id));
    await c.toggleTask(first.id);
    expect(c.taskDone(first.id), isTrue);
    expect(c.taskDone(second.id), isFalse);
    expect(c.totalDone, 1);
  });
}
