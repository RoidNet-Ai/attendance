import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/spec.dart';
import '../data/store.dart';
import '../core/clock.dart' as clock;

/// The marking tool: the criteria, a level for each, the weighted total with the
/// arithmetic that produced it, and the student the mark belongs to.
///
/// A mark that cannot be attached to a child is not part of the class record: it
/// is a number on a screen that nobody can hand back. So this page reads the
/// class list the register and the seating already use, marks one student at a
/// time, and saves the snapshot against that name. The working levels stay on
/// the criteria rows - that is what the chips edit - and every save writes the
/// student's own copy, which is what makes switching back to a student show
/// their mark rather than the last one typed.
class RubricPage extends StatefulWidget {
  const RubricPage({super.key});

  @override
  State<RubricPage> createState() => _RubricPageState();
}

class _RubricPageState extends State<RubricPage> {
  String? _studentId;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    final arabic = c.arabic;
    ExtraStoreSpec? store;
    for (final s in c.spec.extraStores) {
      if (s.screen == 'rubric') store = s;
    }
    if (store == null) {
      return Scaffold(
        body: Center(
          child: Text(
            arabic ? 'لا يوجد سلّم تقييم في هذا التطبيق' : 'No rubric in this app',
          ),
        ),
      );
    }
    final rubric = store;
    ExtraStoreSpec? marks;
    for (final s in c.spec.extraStores) {
      if (s.id == 'marks') marks = s;
    }
    final rows = c
        .extraRecordsOf(rubric.id)
        .where((r) => '${r['criterion'] ?? ''}'.trim().isNotEmpty)
        .toList();

    var weighted = 0.0;
    var weightSum = 0.0;
    final terms = <String>[];
    final levels = <int>[];
    for (final r in rows) {
      final level = _num(r['level']).clamp(1, 4).toDouble();
      final weight = _num(r['weight']);
      final w = weight > 0 ? weight : 0.0;
      weighted += level * w;
      weightSum += w;
      levels.add(level.toInt());
      terms.add('${_trim(level)}×${_trim(w)}');
    }
    final maxTotal = weightSum * 4;
    final percent = maxTotal <= 0 ? 0.0 : weighted / maxTotal * 100;

    // The class list is the roster's own rows, and a student is picked by the
    // row's id rather than by their name. Two children called Mohammed are
    // ordinary in an Arabic class, and a name used as a key gives them one seat,
    // one mark and one register line between them.
    final roster = c.rosterStore;
    final students = <Map<String, String>>[
      if (roster != null)
        for (final r in c.currentRosterRows())
          {'id': '${r['id']}', 'name': '${r[roster.personField]}'.trim()},
    ];
    final allMarks =
        marks == null ? <Map<String, dynamic>>[] : c.extraRecordsOf(marks.id);
    List<Map<String, dynamic>> marksFor(Map<String, String> student) => [
          for (final m in allMarks)
            if (_markBelongsTo(m, student, key: c.nameKey)) m,
        ];
    final chosenId = _studentId ?? (students.isEmpty ? null : students.first['id']);
    final chosen = students.isEmpty
        ? null
        : students.firstWhere(
            (s) => s['id'] == chosenId,
            orElse: () => students.first,
          );
    final chosenMarks =
        chosen == null ? <Map<String, dynamic>>[] : marksFor(chosen);
    final marked = students.where((s) => marksFor(s).isNotEmpty).length;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          arabic ? rubric.record.many(true) : rubric.record.many(false),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (students.isEmpty)
            _RosterHint(arabic: arabic, palette: p)
          else
            _StudentBar(
              students: students,
              chosenId: chosen?['id'],
              marked: marked,
              arabic: arabic,
              palette: p,
              onPick: (id) => _pick(c, rubric, rows, students, allMarks, id),
            ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.primary.withValues(alpha: 0.06),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            arabic ? 'المجموع الموزون' : 'Weighted total',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (chosen != null)
                            Text(
                              arabic
                                  ? 'لـ ${chosen['name']}'
                                  : 'for ${chosen['name']}',
                              style: TextStyle(
                                fontSize: 11,
                                color: p.ink.withValues(alpha: 0.6),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Text(
                      arabic
                          ? '${_trim(weighted)} من ${_trim(maxTotal)}'
                          : '${_trim(weighted)} / ${_trim(maxTotal)}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: p.primary,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  arabic
                      ? '${countedNoun(true, 'criteriaCount', rows.length)} · مجموع الأوزان ${_trim(weightSum)}٪'
                      : '${countedNoun(false, 'criteriaCount', rows.length)} · weights add to ${_trim(weightSum)}%',
                  style: TextStyle(
                    fontSize: 11,
                    color: p.ink.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 6),
                Directionality(
                  textDirection: TextDirection.ltr,
                  child: Text(
                    rows.isEmpty
                        ? (arabic ? 'لا معايير بعد' : 'No criteria yet')
                        : '${terms.join(' + ')} = ${_trim(weighted)}',
                    textAlign: TextAlign.start,
                    style: TextStyle(
                      fontSize: 12,
                      color: p.ink.withValues(alpha: 0.7),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  arabic
                      ? '${_trim(weighted)} من ${_trim(maxTotal)}، أي ${percent.toStringAsFixed(1)}٪'
                      : '${percent.toStringAsFixed(1)}% - ${_trim(weighted)} of ${_trim(maxTotal)}',
                  style: TextStyle(
                    fontSize: 11,
                    color: p.ink.withValues(alpha: 0.55),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          if (marks != null && chosen != null)
            Row(
              children: [
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () => _save(
                      c,
                      marks!,
                      chosen,
                      weighted,
                      maxTotal,
                      levels,
                      chosenMarks,
                    ),
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: Text(
                      _markedToday(chosenMarks)
                          ? (arabic ? 'حدّث درجة اليوم' : "Update today's mark")
                          : (arabic ? 'احفظ الدرجة' : 'Save the mark'),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                if (chosenMarks.isNotEmpty)
                  Text(
                    _marksSummary(chosenMarks, arabic),
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: p.primary,
                    ),
                  ),
              ],
            ),
          const SizedBox(height: 16),
          for (final r in rows) ...[
            _CriterionRow(store: rubric, record: r, arabic: arabic),
            const SizedBox(height: 10),
          ],
          Text(
            arabic
                ? 'العدّ يقيس المعايير المعروضة. ولكل وزن أربعة مستويات، فالدرجة القصوى هي مجموع الأوزان مضروباً في أربعة.'
                : 'The count measures the criteria shown. Each weight has four levels, so the top mark is the weights added up, times four.',
            style: TextStyle(
              fontSize: 11,
              height: 1.4,
              color: p.ink.withValues(alpha: 0.5),
            ),
          ),
          if (students.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(
              arabic ? 'الصف' : 'The class',
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            for (final student in students)
              _ClassRow(
                name: student['name']!,
                marks: marksFor(student),
                selected: student['id'] == chosen?['id'],
                arabic: arabic,
                palette: p,
                onTap: () =>
                    _pick(c, rubric, rows, students, allMarks, student['id']!),
              ),
          ],
        ],
      ),
    );
  }

  /// Switching student loads that student's latest saved levels into the
  /// working criteria, so the chips show the mark that was saved rather than the
  /// last one typed. A student with no mark keeps the levels already on screen:
  /// the teacher's current judgement is a better starting point than a reset.
  Future<void> _pick(
    AppController c,
    ExtraStoreSpec rubric,
    List<Map<String, dynamic>> rows,
    List<Map<String, String>> students,
    List<Map<String, dynamic>> allMarks,
    String studentId,
  ) async {
    setState(() => _studentId = studentId);
    final student = students.firstWhere(
      (s) => s['id'] == studentId,
      orElse: () => students.first,
    );
    final mine = [
      for (final m in allMarks)
        if (_markBelongsTo(m, student, key: c.nameKey)) m,
    ]..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
    if (mine.isEmpty) return;
    final parts = '${mine.last['levels'] ?? ''}'
        .split(',')
        .map((v) => int.tryParse(v.trim()))
        .toList();
    for (var i = 0; i < rows.length && i < parts.length; i++) {
      final level = parts[i];
      if (level == null) continue;
      await c.saveExtra(rubric.id, {
        ...rows[i],
        'level': level.clamp(1, 4),
      });
    }
  }

  /// One mark per student per day: saving twice on the same day corrects that
  /// day's mark instead of adding a second one, and every earlier day stays in
  /// the student's record, which is what a running average is made of.
  Future<void> _save(
    AppController c,
    ExtraStoreSpec marks,
    Map<String, String> student,
    double weighted,
    double maxTotal,
    List<int> levels,
    List<Map<String, dynamic>> existing,
  ) async {
    final now = clock.now();
    final today = isoDate(now);
    final sameDay = existing.where((m) => '${m['date']}' == today).toList();
    final row = <String, dynamic>{
      if (sameDay.isNotEmpty) ...sameDay.first,
      'id': sameDay.isNotEmpty
          ? sameDay.first['id']
          : '${now.microsecondsSinceEpoch}',
      'createdAt': sameDay.isNotEmpty
          ? sameDay.first['createdAt']
          : now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
      'student': student['name'],
      // The roster row's id is the student's identity; the name is what a
      // teacher reads and what a mark written before ids carries.
      'studentId': student['id'],
      'score': weighted,
      'outOf': maxTotal,
      'levels': levels.join(','),
      'date': today,
    };
    await c.saveExtra(marks.id, row);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          c.arabic
              ? 'حُفظت درجة ${student['name']}'
              : 'Marked ${student['name']}: ${_trim(weighted)} of ${_trim(maxTotal)}',
        ),
      ),
    );
  }
}

/// Whether a saved mark is this student's. A mark written before the roster had
/// ids carries only the name, so the name is the fallback - but a mark that has
/// an id is matched by the id alone, which is what keeps two children with the
/// same name apart. The fallback compares the app's name key, not the string:
/// the roster row and the mark may name the same child in the two languages, or
/// with the marks a keyboard adds for free, and a raw comparison loses the mark.
bool _markBelongsTo(
  Map<String, dynamic> mark,
  Map<String, String> student, {
  String Function(String)? key,
}) {
  final id = '${mark['studentId'] ?? ''}'.trim();
  if (id.isNotEmpty) return id == student['id'];
  final k = key ?? foldName;
  return k('${mark['student'] ?? ''}') == k(student['name'] ?? '');
}

bool _markedToday(List<Map<String, dynamic>> marks) {
  final today = isoDate(clock.now());
  return marks.any((m) => '${m['date']}' == today);
}

String _marksSummary(List<Map<String, dynamic>> marks, bool arabic) {
  if (marks.isEmpty) return arabic ? 'بلا درجة' : 'not marked';
  final sorted = [...marks]
    ..sort((a, b) => '${a['date']}'.compareTo('${b['date']}'));
  final latest = sorted.last;
  final score = _num(latest['score']);
  final outOf = _num(latest['outOf']);
  if (sorted.length == 1) {
    return '${_trim(score)} / ${_trim(outOf)}';
  }
  final totalScore = sorted.fold<double>(0, (a, m) => a + _num(m['score']));
  final totalOut = sorted.fold<double>(0, (a, m) => a + _num(m['outOf']));
  final avg = totalOut <= 0 ? 0.0 : totalScore / totalOut * 100;
  return arabic
      ? '${countedNoun(true, 'marksCount', sorted.length)} · معدل ${avg.toStringAsFixed(0)}٪'
      : '${countedNoun(false, 'marksCount', sorted.length)} · avg ${avg.toStringAsFixed(0)}%';
}

/// The student this mark belongs to, and how much of the class is marked.
class _StudentBar extends StatelessWidget {
  const _StudentBar({
    required this.students,
    required this.chosenId,
    required this.marked,
    required this.arabic,
    required this.palette,
    required this.onPick,
  });

  final List<Map<String, String>> students;
  final String? chosenId;
  final int marked;
  final bool arabic;
  final Palette palette;
  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        border: Border.all(color: p.ink.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            arabic ? 'الطالب' : 'Student',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: p.ink.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButton<String>(
              value: chosenId,
              isExpanded: true,
              underline: const SizedBox.shrink(),
              items: [
                for (final s in students)
                  DropdownMenuItem(value: s['id'], child: Text(s['name']!)),
              ],
              onChanged: (v) {
                if (v != null) onPick(v);
              },
            ),
          ),
          // The counted line grows with the language: "3 مصحّحين من 5 طلاب" is
          // longer than "3 من 5 مصحّحاً" was, and the English grew too. Flexible
          // lets it wrap inside the bar instead of pushing the row past its
          // width, which the marking tests caught as a render overflow.
          Flexible(
            child: Text(
              arabic
                  ? '${countedNoun(true, 'markedCount', marked)} من ${countedNoun(true, 'studentsCount', students.length)}'
                  : '${countedNoun(false, 'markedCount', marked)} of ${countedNoun(false, 'studentsCount', students.length)}',
              textAlign: TextAlign.end,
              style: TextStyle(fontSize: 11, color: p.ink.withValues(alpha: 0.6)),
            ),
          ),
        ],
      ),
    );
  }
}

class _RosterHint extends StatelessWidget {
  const _RosterHint({required this.arabic, required this.palette});
  final bool arabic;
  final Palette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.ink.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        arabic
            ? 'أضف طلابك في شاشة المقاعد أولاً: الدرجة تُحفظ باسم طالب من قائمة الصف، لا كرقم على الشاشة.'
            : 'Add your class in Seats first: a mark is saved against a student on the class list, not as a number on a screen.',
        style: TextStyle(fontSize: 12, height: 1.4, color: palette.ink),
      ),
    );
  }
}

/// One name on the class list, with the mark saved against it.
class _ClassRow extends StatelessWidget {
  const _ClassRow({
    required this.name,
    required this.marks,
    required this.selected,
    required this.arabic,
    required this.palette,
    required this.onTap,
  });

  final String name;
  final List<Map<String, dynamic>> marks;
  final bool selected;
  final bool arabic;
  final Palette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final has = marks.isNotEmpty;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Icon(
              has ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 18,
              color: has ? p.primary : p.ink.withValues(alpha: 0.3),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                ),
              ),
            ),
            Text(
              _marksSummary(marks, arabic),
              style: TextStyle(
                fontSize: 12,
                fontWeight: has ? FontWeight.w700 : FontWeight.w400,
                color: has ? p.primary : p.ink.withValues(alpha: 0.45),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

num _num(Object? v) {
  if (v is num) return v;
  return num.tryParse('${v ?? ''}'.trim()) ?? 0;
}

String _trim(num v) =>
    v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(1);

class _CriterionRow extends StatelessWidget {
  const _CriterionRow({
    required this.store,
    required this.record,
    required this.arabic,
  });

  final ExtraStoreSpec store;
  final Map<String, dynamic> record;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    final level = _num(record['level']).clamp(1, 4).toInt();
    final weight = _num(record['weight']);
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: p.ink.withValues(alpha: 0.12)),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  '${record['criterion']}',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                arabic ? '$weight٪' : '$weight%',
                style: TextStyle(
                  fontSize: 12,
                  color: p.ink.withValues(alpha: 0.6),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          // Four chips and the score in one line do not fit a 320 dp card:
          // the row overflowed by 25 dp in both languages. The chips wrap
          // instead, and only when they have to - on a wider phone the four
          // still sit on one line beside the score.
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    for (var band = 1; band <= 4; band++)
                      ChoiceChip(
                        label: Text('$band'),
                        selected: level == band,
                        onSelected: (_) async {
                          final next = Map<String, dynamic>.from(record);
                          next['level'] = band;
                          await c.saveExtra(store.id, next);
                        },
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                _trim(_num(record['level']).clamp(1, 4) * weight),
                style: TextStyle(fontWeight: FontWeight.w800, color: p.primary),
              ),
            ],
          ),
          if ('${record['band1'] ?? ''}'.trim().isNotEmpty ||
              '${record['band4'] ?? ''}'.trim().isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(
              arabic
                  ? 'المستوى 1: ${record['band1'] ?? ''}   ·   المستوى 4: ${record['band4'] ?? ''}'
                  : '1: ${record['band1'] ?? ''}   ·   4: ${record['band4'] ?? ''}',
              style: TextStyle(
                fontSize: 11,
                height: 1.35,
                color: p.ink.withValues(alpha: 0.55),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
