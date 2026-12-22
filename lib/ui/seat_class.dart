import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../core/l10n.dart';
import '../data/store.dart';
import '../core/clock.dart' as clock;

/// Seats a whole class from a pasted list. The competitor's whole convenience is
/// that you do not place thirty names by hand, so this does the same thing and
/// then respects the two rules the app already checks: a keep-apart pair is not
/// put side by side or back to back, and a student who needs the front lands in
/// the first two rows.
Future<void> showSeatClassSheet(BuildContext context, {String? storeId}) async {
  final c = AppScope.of(context);
  final arabic = c.arabic;
  final p = Palette.of(c.spec, Theme.of(context).brightness);
  final names = TextEditingController();
  var layout = 0; // 0 rows, 1 pairs, 2 horseshoe
  var columns = 6;
  // An empty box and a tap used to return in silence, which reads as a broken
  // button. The sheet now says what is missing, in the field's own error line.
  var emptyTap = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheet) => Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              arabic ? 'أجلس الصف' : 'Seat the class',
              style: Theme.of(sheetContext).textTheme.titleMedium,
            ),
            const SizedBox(height: 6),
            Text(
              arabic
                  ? 'الصق الأسماء، اسماً في كل سطر. الأزواج المفروقة والمقاعد الأمامية تُحترم.'
                  : 'Paste the names, one per line. Keep-apart pairs and front-row needs are respected.',
              style: TextStyle(fontSize: 12, color: p.ink.withValues(alpha: 0.6)),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: names,
              maxLines: 5,
              minLines: 3,
              onChanged: (_) {
                if (emptyTap) setSheet(() => emptyTap = false);
              },
              decoration: InputDecoration(
                hintText: 'Ali Hassan\nMariam Yusuf\nOmar Khalid',
                errorText: emptyTap
                    ? (arabic
                          ? 'الصق اسماً واحداً على الأقل.'
                          : 'Paste at least one name.')
                    : null,
                border: const OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int>(
                    initialValue: layout,
                    decoration: InputDecoration(
                      labelText: arabic ? 'الترتيب' : 'Layout',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      DropdownMenuItem(value: 0, child: Text(arabic ? 'صفوف' : 'Rows')),
                      DropdownMenuItem(value: 1, child: Text(arabic ? 'ثنائيات' : 'Pairs')),
                      DropdownMenuItem(value: 2, child: Text(arabic ? 'حدوة' : 'Horseshoe')),
                    ],
                    onChanged: (v) => setSheet(() => layout = v ?? 0),
                  ),
                ),
                const SizedBox(width: 12),
                SizedBox(
                  width: 110,
                  child: DropdownButtonFormField<int>(
                    initialValue: columns,
                    decoration: InputDecoration(
                      labelText: arabic ? 'الأعمدة' : 'Columns',
                      border: const OutlineInputBorder(),
                      isDense: true,
                    ),
                    items: [
                      for (final n in [4, 5, 6, 7, 8])
                        DropdownMenuItem(value: n, child: Text('$n')),
                    ],
                    onChanged: (v) => setSheet(() => columns = v ?? 6),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    onPressed: () async {
                      final list = names.text
                          .split(RegExp(r'[\n,;]+'))
                          .map((e) => e.trim())
                          .where((e) => e.isNotEmpty)
                          .toList();
                      if (list.isEmpty) {
                        setSheet(() => emptyTap = true);
                        return;
                      }
                      final seated = _seat(
                        c,
                        names: list,
                        layout: layout,
                        columns: columns,
                        storeId: storeId,
                      );
                      Navigator.of(sheetContext).pop();
                      if (storeId == null) {
                        await c.replaceAll(seated);
                      } else {
                        await c.replaceExtra(storeId, seated);
                      }
                    },
                    child: Text(arabic ? 'أجلسهم' : 'Seat them'),
                  ),
                ),
                const SizedBox(width: 10),
                TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(arabic ? 'إلغاء' : 'Cancel'),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

List<Map<String, dynamic>> _seat(
  AppController c, {
  required List<String> names,
  required int layout,
  required int columns,
  String? storeId,
}) {
  // In a merged app the class list is its own store, so the seating action reads
  // and writes that store and never the lesson records beside it.
  final source = storeId == null ? c.records : c.extraRecordsOf(storeId);
  // Each pasted name is matched to its own row, one row each. A name -> row map
  // collapses two children who share a name into one seat carrying one child's
  // keep-apart flag, and in an Arabic class two Mohammeds in one room is
  // ordinary rather than an edge case. Taking the first unmatched row for each
  // name keeps them apart and keeps each child's flags with the right child.
  final unmatched = [...source];
  final entries = <_SeatEntry>[];
  for (final name in names) {
    // The same child written with different spacing, capitals or Arabic marks,
    // or in the other language, is the same child, so the row they already have
    // keeps their flags. The app's name key is what knows the two languages are
    // one child; the raw string added the whole class a second time.
    final key = c.nameKey(name);
    final index = unmatched.indexWhere(
      (r) => c.nameKey('${r['student'] ?? ''}') == key,
    );
    entries.add(
      _SeatEntry(name, index < 0 ? null : unmatched.removeAt(index)),
    );
  }
  final front = <int>{
    for (var i = 0; i < entries.length; i++)
      if (entries[i].row?['front'] == true) i,
  };

  // Front-row needs are placed first so they can take the first two rows before
  // anyone else does; the rest follow in the order the teacher pasted them.
  final ordered = <int>[
    for (var i = 0; i < entries.length; i++)
      if (front.contains(i)) i,
    for (var i = 0; i < entries.length; i++)
      if (!front.contains(i)) i,
  ];

  final rows = (ordered.length / columns).ceil().clamp(1, 20);
  final seats = <List<int>>[];
  if (layout == 2) {
    // Horseshoe: along the back of the room, down the right side, along the
    // front, then down the left, which is how the shape is actually walked.
    for (var s = 1; s <= columns; s++) {
      seats.add([rows, s]);
    }
    for (var r = rows - 1; r >= 1; r--) {
      seats.add([r, columns]);
    }
    for (var s = columns - 1; s >= 2; s--) {
      seats.add([1, s]);
    }
    for (var r = 2; r < rows; r++) {
      seats.add([r, 1]);
    }
  } else if (layout == 1) {
    // Pairs: two desks together, then a gap, so column order runs across pairs.
    for (var r = 1; r <= rows; r++) {
      for (var block = 0; block < (columns / 2).ceil(); block++) {
        for (var side = 0; side < 2; side++) {
          final s = block * 2 + side + 1;
          if (s <= columns) seats.add([r, s]);
        }
      }
    }
  } else {
    for (var r = 1; r <= rows; r++) {
      for (var s = 1; s <= columns; s++) {
        seats.add([r, s]);
      }
    }
  }

  String pairTag(int index) => '${entries[index].row?['pair'] ?? ''}'.trim();

  bool clashes(int index, int row, int seat, Map<int, List<int>> placed) {
    final tag = pairTag(index);
    if (tag.isEmpty) return false;
    for (final entry in placed.entries) {
      if (pairTag(entry.key) != tag) continue;
      final other = entry.value;
      if (other[0] == row && (other[1] - seat).abs() == 1) return true;
      if (other[1] == seat && (other[0] - row).abs() == 1) return true;
    }
    return false;
  }

  final placed = <int, List<int>>{};
  final used = <String>{};
  final today = isoDate(clock.now());
  final out = <Map<String, dynamic>>[];

  for (final index in ordered) {
    final name = entries[index].name;
    final wantsFront = front.contains(index);
    List<int>? chosen;
    for (final seat in seats) {
      if (used.contains('${seat[0]}:${seat[1]}')) continue;
      if (wantsFront && seat[0] > 2) continue;
      if (clashes(index, seat[0], seat[1], placed)) continue;
      chosen = seat;
      break;
    }
    // Nothing free that satisfies the rules: take the next free seat rather than
    // leave the student standing, and let the warning count say so afterwards.
    chosen ??= seats.firstWhere(
      (seat) => !used.contains('${seat[0]}:${seat[1]}'),
      orElse: () => [rows, columns],
    );
    used.add('${chosen[0]}:${chosen[1]}');
    placed[index] = chosen;
    final previous = entries[index].row;
    out.add({
      ...?previous,
      'id': previous?['id'] ??
          '${clock.uniqueStamp()}$index',
      'student': name,
      'row': chosen[0],
      'seat': chosen[1],
      'pair': pairTag(index),
      'front': wantsFront,
      'added': previous?['added'] ?? today,
      'notes': previous?['notes'] ?? '',
    });
  }
  // A paste is a list of the children being seated now, not the whole class:
  // anyone the teacher left out keeps the row and the seat they already had.
  // Replacing the store with the pasted names deleted every child who was not
  // pasted, which is a class list losing children to a copy-and-paste.
  final seatedIds = {
    for (final row in out) '${row['id']}',
  };
  for (final row in source) {
    if (seatedIds.contains('${row['id']}')) continue;
    out.add(row);
  }
  return out;
}

/// One pasted name and the roster row it belongs to, if the child is already
/// on the roster.
class _SeatEntry {
  _SeatEntry(this.name, this.row);
  final String name;
  final Map<String, dynamic>? row;
}

/// Reads a pasted class list into names.
///
/// A list out of a document carries a number, a bullet or a stray tab in front
/// of every name, and Arabic-Indic digits number the lines in an Arabic
/// document. The markers go, the name stays, and a name pasted twice is one
/// name: the same child written twice is not two children.
List<String> parseNames(String text, {NameBook? names}) {
  final out = <String>[];
  final seen = <String>{};
  for (final raw in text.split(RegExp(r'[\n,;\u060C\u061B]+'))) {
    // Arabic-Indic digits first: an Arabic document numbers its lines ٢٩ not 29,
    // and a marker is only a marker once the digits are the same digits.
    var name = latinDigits(raw);
    name = name.replaceAll(RegExp(r'^[\s\-\u2022\*\u00B7]+'), '').trim();
    name = name.replaceFirst(RegExp(r'^\d+[\.\)]\s*'), '');
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (name.isEmpty) continue;
    if (!seen.add(names?.key(name) ?? rosterKey(name))) continue;
    out.add(name);
  }
  return out;
}

/// Adds names to the class list without seating anyone.
///
/// The seat-the-class sheet places a class in a room, which asks the teacher for
/// a layout before she has one. This is the first thing she actually does: put
/// the list in. Names already on the list are counted and skipped, so a paste
/// that overlaps last week's list adds the new children and nothing else.
Future<void> showAddNamesSheet(
  BuildContext context, {
  required String storeId,
}) async {
  final c = AppScope.of(context);
  final arabic = c.arabic;
  final p = Palette.of(c.spec, Theme.of(context).brightness);
  final names = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheet) {
        final parsed = parseNames(names.text, names: c.names);
        final fresh = [
          for (final name in parsed)
            if (!c.rosterKeys.contains(c.nameKey(name))) name,
        ];
        final known = parsed.length - fresh.length;
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                arabic ? 'أضف أسماء' : 'Add names',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                arabic
                    ? 'الصق قائمة الصف، اسماً في كل سطر. من هو على القائمة يُعدّ ولا يُضاف مرتين.'
                    : 'Paste your class list, one name per line. Anyone already on the list is counted, not added twice.',
                style: TextStyle(
                  fontSize: 12,
                  color: p.ink.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: names,
                maxLines: 6,
                minLines: 3,
                onChanged: (_) => setSheet(() {}),
                decoration: InputDecoration(
                  hintText: 'Ali Hassan\nMariam Yusuf\nOmar Khalid',
                  border: const OutlineInputBorder(),
                  isDense: true,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                parsed.isEmpty
                    ? (arabic ? 'لا أسماء بعد' : 'No names yet')
                    : arabic
                    ? '${countedNoun(true, 'namesToAdd', fresh.length)} · $known على القائمة'
                    : '${countedNoun(false, 'namesToAdd', fresh.length)} · $known already on the list',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: fresh.isEmpty
                      ? p.ink.withValues(alpha: 0.5)
                      : p.primary,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton(
                      onPressed: fresh.isEmpty
                          ? null
                          : () async {
                              // The same append the roster's own add path uses,
                              // so a name lands in the field this app reads and
                              // never twice.
                              for (final name in fresh) {
                                await c.ensureOnRoster(name);
                              }
                              if (sheetContext.mounted) {
                                Navigator.of(sheetContext).pop();
                              }
                            },
                      child: Text(
                        arabic ? 'أضف ${fresh.length}' : 'Add ${fresh.length}',
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  TextButton(
                    onPressed: () => Navigator.of(sheetContext).pop(),
                    child: Text(arabic ? 'إلغاء' : 'Cancel'),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    ),
  );
}
