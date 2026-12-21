import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';
import '../data/store.dart';

/// One child under two names, merged the way the teacher says.
///
/// The app offers pairs it can see (علي and على, or مريم beside مريم يوسف) but
/// it cannot see the pair it should never guess at: the same child written in
/// Arabic on the roster and in Latin letters in the register. So the sheet also
/// opens with two empty pickers, and the teacher names the two rows herself.
Future<void> showMergeSheet(
  BuildContext context, {
  DuplicatePair? pair,
  String? first,
  String? second,
}) async {
  final c = AppScope.of(context);
  final arabic = c.arabic;
  final p = Palette.of(c.spec, Theme.of(context).brightness);
  final names = c.rosterNames;
  var a = pair?.a ?? first ?? '';
  var b = pair?.b ?? second ?? '';
  // The fuller name is the better one to keep: it is the one with the family
  // name on it, and a register that says مريم يوسف is worth more than one that
  // says مريم. The teacher can pick the other.
  var keep = a.length >= b.length ? a : b;
  var busy = false;

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheet) {
        final drop = keep == a ? b : a;
        final ready = a.isNotEmpty && b.isNotEmpty && a != b;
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
                    arabic ? 'دمج اسمين' : 'Merge two names',
                    style: Theme.of(sheetContext).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    arabic
                        ? 'طفل واحد مكتوب مرتين. اختر الاسم الذي يبقى، وكل سطر مسجّل بالاسم الآخر ينتقل إليه.'
                        : 'One child written twice. Pick the name that stays; every line under the other name moves to it.',
                    style: TextStyle(
                      fontSize: 12,
                      color: p.ink.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (pair == null) ...[
                    DropdownButtonFormField<String>(
                      initialValue: a.isEmpty ? null : a,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: arabic ? 'الاسم الأول' : 'First name',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final name in names)
                          DropdownMenuItem(
                            value: name,
                            child: Text(
                              c.seatNote(name).isEmpty
                                  ? name
                                  : '$name · ${c.seatNote(name)}',
                              style: const TextStyle(fontSize: 13),
                            ),
                          ),
                      ],
                      onChanged: (v) => setSheet(() {
                        a = v ?? '';
                        keep = a.length >= b.length ? a : b;
                      }),
                    ),
                    const SizedBox(height: 10),
                    DropdownButtonFormField<String>(
                      initialValue: b.isEmpty ? null : b,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: arabic ? 'الاسم الثاني' : 'Second name',
                        border: const OutlineInputBorder(),
                        isDense: true,
                      ),
                      items: [
                        for (final name in names)
                          if (name != a)
                            DropdownMenuItem(
                              value: name,
                              child: Text(
                                c.seatNote(name).isEmpty
                                    ? name
                                    : '$name · ${c.seatNote(name)}',
                                style: const TextStyle(fontSize: 13),
                              ),
                            ),
                      ],
                      onChanged: (v) => setSheet(() {
                        b = v ?? '';
                        keep = a.length >= b.length ? a : b;
                      }),
                    ),
                    const SizedBox(height: 14),
                  ],
                  if (ready) ...[
                    Text(
                      arabic ? 'الاسم الذي يبقى' : 'The name that stays',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.ink.withValues(alpha: 0.55),
                      ),
                    ),
                    for (final name in [a, b])
                      InkWell(
                        onTap: () => setSheet(() => keep = name),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(
                                keep == name
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_unchecked,
                                size: 18,
                                color: keep == name
                                    ? p.primary
                                    : p.ink.withValues(alpha: 0.4),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(fontSize: 13),
                                    ),
                                    if (c.seatNote(name).isNotEmpty)
                                      Text(
                                        c.seatNote(name),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color:
                                              p.ink.withValues(alpha: 0.55),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    const SizedBox(height: 6),
                    _MergeSummary(
                      first: a,
                      second: b,
                      keep: keep,
                      busy: busy,
                      arabic: arabic,
                      color: p.primary,
                      loadPreview: () => ready && !busy
                          ? c.mergeStudents(
                              keep: keep, drop: drop, dryRun: true)
                          : Future.value(const <String, int>{}),
                    ),
                    const SizedBox(height: 14),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton(
                          onPressed: !ready || busy
                              ? null
                              : () async {
                                  setSheet(() => busy = true);
                                  await c.mergeStudents(
                                    keep: keep,
                                    drop: drop,
                                  );
                                  if (sheetContext.mounted) {
                                    Navigator.of(sheetContext).pop();
                                  }
                                },
                          child: Text(arabic ? 'دمج' : 'Merge'),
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

class _MergeSummary extends StatefulWidget {
  const _MergeSummary({
    required this.first,
    required this.second,
    required this.keep,
    required this.busy,
    required this.arabic,
    required this.color,
    required this.loadPreview,
  });

  final String first;
  final String second;
  final String keep;
  final bool busy;
  final bool arabic;
  final Color color;
  final Future<Map<String, int>> Function() loadPreview;

  @override
  State<_MergeSummary> createState() => _MergeSummaryState();
}

class _MergeSummaryState extends State<_MergeSummary> {
  late Future<Map<String, int>> _preview;

  @override
  void initState() {
    super.initState();
    _preview = widget.loadPreview();
  }

  @override
  void didUpdateWidget(covariant _MergeSummary oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.first != widget.first ||
        oldWidget.second != widget.second ||
        oldWidget.keep != widget.keep ||
        oldWidget.busy != widget.busy) {
      _preview = widget.loadPreview();
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Map<String, int>>(
        future: _preview,
        builder: (context, snapshot) {
          final lines = snapshot.data?['lines'] ?? 0;
          final days = snapshot.data?['days'] ?? 0;
          return Text(
            widget.arabic
                ? '${_arMoved(lines, widget.keep)}${days > 0 ? ' · ${_arDays(days)} فيه سطران، يبقى سطر "${widget.keep}"' : ''}'
                : '$lines ${lines == 1 ? 'line' : 'lines'} move to "${widget.keep}"${days > 0 ? ' · $days ${days == 1 ? 'day has' : 'days have'} a line under both names; the line under "${widget.keep}" stays' : ''}',
            style: TextStyle(
              fontSize: 12,
              height: 1.4,
              fontWeight: FontWeight.w700,
              color: widget.color,
            ),
          );
        },
      );
}

/// A line count and its verb, in the form the count asks for: one line moves,
/// two lines move, three lines move - and the verb changes with it.
String _arMoved(int n, String keep) {
  if (n == 1) return 'سطر واحد ينتقل إلى "$keep"';
  if (n == 2) return 'سطران ينتقلان إلى "$keep"';
  if (n >= 3 && n <= 10) return '$n أسطر تنتقل إلى "$keep"';
  return '$n سطراً ينتقل إلى "$keep"';
}

String _arDays(int n) {
  if (n == 1) return 'يوم واحد';
  if (n == 2) return 'يومان';
  if (n >= 3 && n <= 10) return '$n أيام';
  return '$n يوماً';
}
