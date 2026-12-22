import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import '../app.dart';
import '../core/l10n.dart';
import '../core/theme.dart';
import '../data/photos.dart';
import '../data/spec.dart';
import '../data/store.dart';
import '../report/export.dart';
import 'merge_names.dart';
import 'photo_capture_page.dart';
import 'roster_leave.dart';
import 'seat_class.dart';

/// The seating tool: the room as a grid, the two rules the app can check, and
/// a count of what the grid shows rather than of what is in the store.
///
/// This screen exists because a teacher's app is three jobs, and seating is one
/// of them: it reads its own store, so seating rows never borrow the lesson
/// fields and the seat count never borrows the lesson count.
class SeatingPage extends StatelessWidget {
  const SeatingPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    final arabic = c.arabic;
    ExtraStoreSpec? store;
    for (final s in c.spec.extraStores) {
      if (s.screen == 'grid') store = s;
    }
    if (store == null) {
      return Scaffold(
        body: Center(
          child: Text(arabic ? 'لا يوجد جلوس في هذا التطبيق' : 'No seating in this app'),
        ),
      );
    }
    // A child who has left keeps their row and their register lines, but not
    // their place on this grid: the room a teacher is looking at is the class
    // she has now.
    final students = c.currentRosterRows();
    // The roster and the room are two different lists, and the screen used to
    // print the roster's size beside a room built from the seats it could see:
    // fourteen students on the list, nine desks in the room, and eight rows
    // counted below. The tile, the room line and the row lines all count the
    // seats now, and the names without a seat are stated rather than folded in.
    final placed = students
        .where((r) => _int(r['row']) > 0 && _int(r['seat']) > 0)
        .toList();
    final unplaced = students.length - placed.length;
    final duplicates = c.duplicateNames;

    var rows = 0;
    var cols = 0;
    for (final r in placed) {
      final row = _int(r['row']);
      final seat = _int(r['seat']);
      if (row > rows) rows = row;
      if (seat > cols) cols = seat;
    }
    if (rows < 1) rows = 1;
    if (cols < 1) cols = 1;

    Map<String, dynamic>? at(int row, int seat) {
      for (final r in students) {
        if (_int(r['row']) == row && _int(r['seat']) == seat) return r;
      }
      return null;
    }

    bool needsFront(Map<String, dynamic> r) => r['front'] == true && _int(r['row']) > 2;

    bool keepApartViolation(Map<String, dynamic> r) {
      final tag = '${r['pair'] ?? ''}'.trim();
      if (tag.isEmpty) return false;
      for (final other in students) {
        if (identical(other, r)) continue;
        if ('${other['pair'] ?? ''}'.trim() != tag) continue;
        final sideBySide = _int(other['row']) == _int(r['row']) &&
            (_int(other['seat']) - _int(r['seat'])).abs() == 1;
        final backToBack = _int(other['seat']) == _int(r['seat']) &&
            (_int(other['row']) - _int(r['row'])).abs() == 1;
        if (sideBySide || backToBack) return true;
      }
      return false;
    }

    // A rule about where a student sits is a statement about a student who is
    // sitting somewhere: a name with no seat cannot be in the wrong row and
    // cannot be past row 4, so it is not in these denominators.
    final frontCount = placed.where(needsFront).length;
    // How many need the front, wherever they sit, against how many of those
    // are in the wrong row: the line reports one against the other.
    final frontNeeded = placed.where((r) => r['front'] == true).length;
    // Two different numbers, which the line used to print as one: the pairs the
    // teacher recorded, and the pairs of them that are actually sitting
    // together. Counting the recorded ones by the violating ones said "no pairs
    // recorded" to a teacher with four of them, none of which happened to be
    // side by side today.
    final recordedPairs = <String>{};
    for (final r in students) {
      final tag = '${r['pair'] ?? ''}'.trim();
      if (tag.isNotEmpty) recordedPairs.add(tag);
    }
    final pairTags = <String>{};
    for (final r in students) {
      if (keepApartViolation(r)) pairTags.add('${r['pair']}'.trim());
    }
    final pairCount = pairTags.length;
    final warnings = frontCount + pairCount;
    // Counted from the seated children, the same population the line divides
    // by: a row 5 with no seat in it is not a child sitting past row 4.
    final beyondFour = placed.where((r) => _int(r['row']) > 4).length;

    // A seat tile shows the name the teacher calls the child by, not initials.
    // With a class of thirty, "MY" and "MH" beside each other are not a list
    // anyone can read across a room, and the whole claim of this screen is that
    // what is shown is what can be defended. The first name fits the tile; when
    // two children share one, the last initial follows it so they stay apart.
    final firstNameCounts = <String, int>{};
    for (final r in students) {
      final name = '${r['student'] ?? ''}'.trim();
      if (name.isEmpty) continue;
      final first = name.split(RegExp(r'\s+')).first;
      firstNameCounts[first] = (firstNameCounts[first] ?? 0) + 1;
    }
    String seatLabel(String name) {
      final parts =
          name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
      if (parts.isEmpty) return '';
      final first = parts.first;
      if (parts.length == 1) return first;
      final shared = (firstNameCounts[first] ?? 0) > 1;
      return shared ? '$first ${parts.last.characters.first}' : first;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          arabic ? store.record.many(true) : store.record.many(false),
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            heroTag: 'add-student',
            tooltip: arabic ? 'أضف طالباً' : 'Add a student',
            onPressed: () async {
              final name = await showAddStudentDialog(context);
              if (name == null) return;
              await c.ensureOnRoster(name);
            },
            child: const Icon(Icons.person_add_alt),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.small(
            heroTag: 'add-names',
            tooltip: arabic ? 'أضف أسماء' : 'Add names',
            onPressed: () => showAddNamesSheet(context, storeId: store!.id),
            child: const Icon(Icons.group_add_outlined),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.small(
            heroTag: 'seat-cards',
            tooltip: arabic ? 'بطاقات المقاعد' : 'Print seat cards',
            onPressed: () async {
              final file = await buildSeatCards(c, store!.id);
              if (file == null) return;
              await shareFile(file, subject: c.spec.name(arabic));
            },
            child: const Icon(Icons.print_outlined),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.small(
            heroTag: 'photograph-class',
            tooltip: arabic ? 'صوّر الصف' : 'Photograph the class',
            // The capture flow was written and had no way in: the photos live in
            // the app's own documents directory and nothing uploads them, but a
            // screen nobody can open keeps no photo at all. It sits on the
            // chart because that is where a teacher is when the class walks in.
            onPressed: () async {
              final dir = await getApplicationDocumentsDirectory();
              final photos = await PhotoStore.open(dir);
              if (!context.mounted) return;
              final seated = placed.map((r) => '${r[store!.personField] ?? ''}'.trim())
                  .where((n) => n.isNotEmpty)
                  .toList();
              await Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => PhotoCapturePage(
                  c: c,
                  photos: photos,
                  names: seated.isEmpty
                      ? students
                          .map((r) => '${r[store!.personField] ?? ''}'.trim())
                          .where((n) => n.isNotEmpty)
                          .toList()
                      : seated,
                ),
              ));
            },
            child: const Icon(Icons.photo_camera_outlined),
          ),
          const SizedBox(height: 10),
          FloatingActionButton.extended(
            heroTag: 'seat-class',
            onPressed: () => showSeatClassSheet(context, storeId: store!.id),
            icon: const Icon(Icons.event_seat_outlined),
            label: Text(arabic ? 'أجلس الصف' : 'Seat the class'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
        children: [
          _Figures(
            seated: placed.length,
            warnings: warnings,
            beyondFour: beyondFour,
            arabic: arabic,
          ),
          const SizedBox(height: 16),
          if (c.rosterNote != null) ...[
            _RosterNote(note: c.rosterNote!, arabic: arabic),
            const SizedBox(height: 12),
          ],
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: p.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  arabic ? 'السبورة في الأعلى' : 'The board is at the top',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: p.ink.withValues(alpha: 0.55),
                  ),
                ),
                const SizedBox(height: 8),
                for (var row = 1; row <= rows; row++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 28,
                          child: Text(
                            '$row',
                            style: TextStyle(
                              fontSize: 11,
                              color: p.ink.withValues(alpha: 0.45),
                            ),
                          ),
                        ),
                        for (var seat = 1; seat <= cols; seat++)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 2),
                              child: _SeatCell(
                                student: at(row, seat),
                                seatLabel: seatLabel,
                                warn: (s) =>
                                    needsFront(s) || keepApartViolation(s),
                                arabic: arabic,
                                onTap: at(row, seat) == null
                                    ? null
                                    : () => showStudentSheet(
                                          context,
                                          name:
                                              '${at(row, seat)!['student']}',
                                        ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _WarningList(
            students: students,
            needsFront: needsFront,
            keepApart: keepApartViolation,
            arabic: arabic,
          ),
          const SizedBox(height: 14),
          _Section(
            title: arabic ? 'الغرفة' : 'The room',
            lines: [
              // Every number in this line comes from the same rows and cols
              // the grid above is drawn from, so the sentence and the chart
              // cannot disagree. Written as "so many rows, so many seats in
              // each" rather than "rows x seats", because Arabic multiplies a
              // dual badly: "صفان × مقعدان" is not how anyone says it.
              arabic
                  ? '${countedNoun(true, 'rowsCount', rows)}، في كل صف ${countedNoun(true, 'seatsCount', cols)}، والمجموع ${countedNoun(true, 'seatsCount', rows * cols)}، منها ${countedNoun(true, 'seatsTaken', placed.length)}'
                  : '${countedNoun(false, 'rowsCount', rows)}, ${countedNoun(false, 'seatsCount', cols)} in each, ${countedNoun(false, 'seatsCount', rows * cols)} in all, ${countedNoun(false, 'seatsTaken', placed.length)}',
              if (unplaced > 0)
                arabic
                    ? '$unplaced على القائمة بلا مقعد بعد'
                    : '$unplaced on the list with no seat yet',
              arabic
                  ? 'السبورة في الأعلى، والصف الأول أقربها'
                  : 'The board is at the top; row 1 is nearest to it',
            ],
          ),
          const SizedBox(height: 10),
          _Section(
            title: arabic ? 'الصفوف' : 'By row',
            lines: [
              for (var row = 1; row <= rows; row++)
                arabic
                    ? 'الصف ${_arRow(row)}: ${_arSeated(students.where((r) => _int(r['row']) == row).length)}'
                    : 'Row $row: ${countedNoun(false, 'seatedCount', students.where((r) => _int(r['row']) == row).length)}',
            ],
          ),
          const SizedBox(height: 10),
          _Section(
            title: arabic ? 'القواعد التي يفحصها التطبيق' : 'The rules this checks',
            lines: [
              // Three counts against a population, each in the form its number
              // asks for: "واحد من 8" rather than "1 من 8", and "لا أحد" rather
              // than "0 من 8" - a count of nothing is said, not numbered.
              arabic
                  ? 'التفريق: ${recordedPairs.isEmpty ? 'لا ثنائيات مسجّلة' : '${countedNoun(true, 'pairsRecorded', recordedPairs.length)}، ${countedNoun(true, 'violationsCount', pairCount)}'}'
                  : 'Keep-apart: ${recordedPairs.isEmpty ? 'no pairs recorded' : '${countedNoun(false, 'pairsRecorded', recordedPairs.length)}, ${countedNoun(false, 'violationsCount', pairCount)}' }',

              arabic
                  ? (frontNeeded == 0
                      ? 'المقدمة: لا أحد بحاجة إلى الصف الأول'
                      : 'المقدمة: ${_arOf(frontNeeded, placed.length)} بحاجة إلى الصف الأول، ${frontCount == 0 ? 'ولا أحد في غير موضعه' : 'و${_arOf(frontCount, placed.length)} في غير موضعه'}')
                  : (frontNeeded == 0
                      ? 'Front row: nobody needs it'
                      : 'Front row: $frontNeeded of ${placed.length} need it, ${frontCount == 0 ? 'all in place' : '$frontCount in the wrong row'}'),
              arabic
                  ? 'البعد عن السبورة: ${beyondFour == 0 ? 'لا أحد' : _arOf(beyondFour, placed.length)} بعد الصف الرابع'
                  : 'Distance from the board: $beyondFour of ${placed.length} sit beyond row 4',
            ],
          ),
          if (duplicates.isNotEmpty) ...[
            const SizedBox(height: 10),
            _Duplicates(pairs: duplicates, arabic: arabic),
          ],
          const SizedBox(height: 12),
          Text(
            arabic
                ? 'التحذير واحد لكل ما يلزم إصلاحه: طالب في الصف الخطأ، أو ثنائي مطلوب تفريقه متجاوراً. العدّ يقيس المقاعد المشغولة.'
                : 'A warning is one thing to fix: a student in the wrong row, or a keep-apart pair sitting together. The counts measure the seats taken.',
            style: TextStyle(fontSize: 11, height: 1.4, color: p.ink.withValues(alpha: 0.5)),
          ),
        ],
      ),
    );
  }
}

/// A count against a population, in the form its number asks for. A zero is
/// said rather than numbered: "0 من 8" is not how a sentence about nobody goes.
String _arOf(int n, int total) {
  if (n == 1) return 'واحد من $total';
  if (n == 2) return 'اثنان من $total';
  return '$n من $total';
}

/// A row said in words, so the row number and the count beside it never run
/// together. "الصف 2: 3 في مقاعدهم" reads as the score 2:3; "الصف الثاني: 3 في
/// مقاعدهم" cannot.
String _arRow(int n) {
  const words = [
    'الأول',
    'الثاني',
    'الثالث',
    'الرابع',
    'الخامس',
    'السادس',
    'السابع',
    'الثامن',
    'التاسع',
    'العاشر',
    'الحادي عشر',
    'الثاني عشر',
  ];
  if (n >= 1 && n <= words.length) return words[n - 1];
  return 'رقم $n';
}

int _int(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}'.trim()) ?? 0;
}

class _Figures extends StatelessWidget {
  const _Figures({
    required this.seated,
    required this.warnings,
    required this.beyondFour,
    required this.arabic,
  });

  final int seated;
  final int warnings;
  final int beyondFour;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    Widget figure(String value, String label, {Color? colour}) => Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
            margin: const EdgeInsetsDirectional.only(end: 8),
            decoration: BoxDecoration(
              color: p.primary.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: colour ?? p.primary,
                  ),
                ),
                Text(
                  label,
                  style: TextStyle(fontSize: 11, color: p.ink.withValues(alpha: 0.6)),
                ),
              ],
            ),
          ),
        );
    return Row(
      children: [
        figure('$seated', arabic ? 'في مقاعدهم' : 'seated'),
        figure(
          '$warnings',
          // The figure above the label is the number, so the label is the
          // noun alone: "1 تحذير", not "1 تحذير واحد", which counted the same
          // thing twice.
          arabic
              ? (warnings == 1
                  ? 'تحذير'
                  : (warnings <= 10 ? 'تحذيرات' : 'تحذيراً'))
              : (warnings == 1 ? 'warning' : 'warnings'),
          colour: warnings == 0 ? p.primary : p.warning,
        ),
        figure('$beyondFour', arabic ? 'بعد الصف الرابع' : 'beyond row 4'),
      ],
    );
  }
}

class _SeatCell extends StatelessWidget {
  const _SeatCell({
    required this.student,
    required this.seatLabel,
    required this.warn,
    required this.arabic,
    this.onTap,
  });

  final Map<String, dynamic>? student;
  final String Function(String) seatLabel;
  final bool Function(Map<String, dynamic>) warn;
  final bool arabic;

  /// A seat with a child in it opens that child's card: where a teacher edits
  /// the child rather than the room.
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    final s = student;
    final flagged = s != null && warn(s);
    return InkWell(
      onTap: s == null ? null : onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
      height: 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        // A flagged seat is the only coloured one. An ordinary seat keeps the
        // card's own surface, because a tint on every desk reads as a warning on
        // every desk and the count then contradicts the picture.
        color: s == null
            ? Colors.transparent
            : (flagged ? p.warning.withValues(alpha: 0.22) : p.ink.withValues(alpha: 0.05)),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: s == null
              ? p.ink.withValues(alpha: 0.10)
              : (flagged ? p.warning : p.ink.withValues(alpha: 0.18)),
        ),
      ),
      child: s == null
          ? const SizedBox.shrink()
          : Text(
              seatLabel('${s['student']}'),
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: flagged ? p.warning : p.ink,
              ),
            ),
      ),
    );
  }
}

class _WarningList extends StatelessWidget {
  const _WarningList({
    required this.students,
    required this.needsFront,
    required this.keepApart,
    required this.arabic,
  });

  final List<Map<String, dynamic>> students;
  final bool Function(Map<String, dynamic>) needsFront;
  final bool Function(Map<String, dynamic>) keepApart;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    final lines = <String>[];
    final seenPairs = <String>{};
    for (final s in students) {
      if (needsFront(s)) {
        lines.add(arabic
            ? '${s['student']} يحتاج المقدمة وهو في الصف ${_int(s['row'])}'
            : '${s['student']} needs the front and sits in row ${_int(s['row'])}');
      }
      final tag = '${s['pair'] ?? ''}'.trim();
      if (tag.isNotEmpty && keepApart(s) && seenPairs.add(tag)) {
        lines.add(arabic
            ? 'ثنائي «$tag» متجاور'
            : 'Keep-apart pair "$tag" is sitting together');
      }
    }
    if (lines.isEmpty) {
      return Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: p.primary.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          arabic ? 'لا تحذيرات: القواعد محترمة كما هي الآن.' : 'No warnings: the rules hold as it stands.',
          style: TextStyle(fontSize: 12, color: p.ink.withValues(alpha: 0.7)),
        ),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final line in lines)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.warning_amber_rounded, size: 16, color: p.warning),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(line, style: TextStyle(fontSize: 12, color: p.ink)),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

/// The roster can hold one child twice: the same name with the letter Arabic
/// writes two ways, or a first name beside a full one. The card offers the pair
/// and says what happens if she agrees. Nothing moves until she says so.
class _Duplicates extends StatelessWidget {
  const _Duplicates({required this.pairs, required this.arabic});

  final List<DuplicatePair> pairs;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.primary.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            arabic ? 'اسم واحد، اسمان' : 'One child, two names',
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          Text(
            arabic
                ? 'قد يكون هذان الاسمان لطفل واحد. لا يتغيّر شيء حتى تختار.'
                : 'These two names may be one child. Nothing changes until you choose.',
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: p.ink.withValues(alpha: 0.6),
            ),
          ),
          for (final pair in pairs) ...[
            const SizedBox(height: 10),
            for (final name in [pair.a, pair.b])
              Padding(
                padding: const EdgeInsets.only(bottom: 2),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    // The two names can look identical; the seat is what tells
                    // the teacher which child is which.
                    Text(
                      c.seatNote(name),
                      style: TextStyle(
                        fontSize: 11,
                        color: p.ink.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 2),
            Wrap(
              spacing: 6,
              children: [
                TextButton(
                  onPressed: () => showMergeSheet(
                    context,
                    first: pair.a,
                    second: pair.b,
                  ),
                  child: Text(arabic ? 'طفل واحد' : 'Same child'),
                ),
                TextButton(
                  onPressed: () => c.dismissDuplicate(pair),
                  child: Text(
                    arabic ? 'ليسا واحداً' : 'Not the same',
                    style: TextStyle(color: p.ink.withValues(alpha: 0.6)),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

/// What the roster migration recognised, in one line, on the screen that shows
/// the class.
///
/// The migration now compares names across the two languages, so it can see a
/// register row as a child already on the list and leave the list alone. That is
/// the right answer and an invisible one: a teacher whose class read fourteen
/// yesterday and eight today deserves the sentence that says why. The pairs the
/// migration found are stated too, because it kept both rows rather than merging
/// them; the sheet below is where she answers.
class _RosterNote extends StatelessWidget {
  const _RosterNote({required this.note, required this.arabic});

  final Map<String, dynamic> note;
  final bool arabic;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    final bridged = _int(note['bridged']);
    final pairs = _int(note['pairs']);
    final size = _int(note['classSize']);
    final lines = <String>[
      if (bridged > 0)
        arabic
            ? _arBridged(bridged, size)
            : '$bridged of your register\'s names are children already on the list, written in the other language. Nobody was added twice, and the class is $size.',
      if (pairs > 0)
        arabic
            ? _arPairs(pairs)
            : '$pairs ${pairs == 1 ? 'pair of names' : 'pairs of names'} on the list may be one child. All of them are kept, and the question about them is below.',
    ];
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 6, 4),
      decoration: BoxDecoration(
        color: p.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                line,
                style: TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: p.primary,
                ),
              ),
            ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => c.dismissRosterNote(),
              child: Text(arabic ? 'فهمت' : 'Got it'),
            ),
          ),
        ],
      ),
    );
  }
}

/// The names the migration recognised, in the Arabic the count asks for: one
/// name, two names, three names, each with its own verb and pronoun.
String _arBridged(int n, int size) {
  if (n == 1) {
    return 'اسم واحد في سجلك هو طالب في القائمة، مكتوب باللغة الأخرى. لم يُضف أحد مرتين، والصف $size.';
  }
  if (n == 2) {
    return 'اسمان في سجلك هما طالبان في القائمة، مكتوبان باللغة الأخرى. لم يُضف أحد مرتين، والصف $size.';
  }
  if (n <= 10) {
    return '$n أسماء في سجلك هي طلاب في القائمة، مكتوبة باللغة الأخرى. لم يُضف أحد مرتين، والصف $size.';
  }
  return '$n اسماً في سجلك هي طلاب في القائمة، مكتوبة باللغة الأخرى. لم يُضف أحد مرتين، والصف $size.';
}

String _arPairs(int n) {
  if (n == 1) {
    return 'زوج من الأسماء على القائمة يبدو لطفل واحد. الاثنان محفوظان، والسؤال عنه في الأسفل.';
  }
  if (n == 2) {
    return 'زوجان من الأسماء على القائمة يبدوان لطفل واحد. الاثنان محفوظان، والسؤال عنهما في الأسفل.';
  }
  return '$n أزواج من الأسماء على القائمة تبدو لطفل واحد. الجميع محفوظ، والسؤال عنها في الأسفل.';
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.lines});
  final String title;
  final List<String> lines;

  @override
  Widget build(BuildContext context) {
    final c = AppScope.of(context);
    final p = Palette.of(c.spec, Theme.of(context).brightness);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: p.ink.withValues(alpha: 0.03),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: p.ink.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          for (final line in lines)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                line,
                style: TextStyle(fontSize: 12, height: 1.35, color: p.ink.withValues(alpha: 0.75)),
              ),
            ),
        ],
      ),
    );
  }
}

/// Seated counts in the Arabic a register uses: two take the dual, three to ten
/// the plural, and above that the counted singular.
String _arSeated(int n) =>
    n == 0 ? 'لا أحد' : countedNoun(true, 'seatedCount', n);

/// One child, one name: the roster is the only list of children the app has,
/// and this is where a teacher adds to it. The register and the marking grid
/// read the same rows.
Future<String?> showAddStudentDialog(BuildContext context) async {
  final c = AppScope.of(context);
  final arabic = c.arabic;
  final field = TextEditingController();
  final name = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(arabic ? 'أضف طالباً' : 'Add a student'),
      content: TextField(
        controller: field,
        autofocus: true,
        decoration: InputDecoration(
          labelText: arabic ? 'الاسم' : 'Name',
          hintText: arabic ? 'مثال: منى صالح' : 'e.g. Mona Saleh',
        ),
        onSubmitted: (v) => Navigator.of(ctx).pop(v.trim()),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(c.strings.t('cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(field.text.trim()),
          child: Text(c.strings.t('save')),
        ),
      ],
    ),
  );
  field.dispose();
  if (name == null || name.isEmpty) return null;
  return name;
}
