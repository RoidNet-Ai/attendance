import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../data/spec.dart';

import 'signature.dart';
import 'widgets.dart';

/// The plan of a merged app: the week, over the store that holds the lessons.
///
/// The register, the seats and the marks each have their own screen because
/// each answers a different question. The plan's question is "what does this
/// week hold", so the screen is the week card and the lessons under it, drawn
/// from the plan store rather than from the app's primary records.
class PlanPage extends StatelessWidget {
  const PlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final s = c.strings;
    ExtraStoreSpec? plan;
    for (final store in c.spec.extraStores) {
      if (store.screen == 'plan') plan = store;
    }
    if (plan == null) {
      return Scaffold(body: Center(child: Text(s.t('noRecordsTitle'))));
    }
    final rows = c.extraRecordsOf(plan.id);
    final record = plan.record;
    return Scaffold(
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 120),
        children: [
          PageHeader(title: record.many(c.arabic)),
          const SizedBox(height: 8),
          WeekPlanCard(storeId: plan.id),
          const SizedBox(height: 4),
          SectionCard(
            title: c.arabic ? 'دروس الأسبوع' : 'Lessons this week',
            child: rows.isEmpty
                ? Text(s.t('noRecordsTitle'))
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (final r in rows.take(20))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${r[record.dateField] ?? ''} · '
                            '${r[record.groupField] ?? ''} · '
                            '${r[record.titleField] ?? ''}',
                            style: const TextStyle(fontSize: 13, height: 1.35),
                          ),
                        ),
                      if (rows.length > 20)
                        Text(
                          c.arabic
                              ? 'وأكثر من ذلك في السجل'
                              : 'and the rest in the records list',
                          style: const TextStyle(fontSize: 12),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
