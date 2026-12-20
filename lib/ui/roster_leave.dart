import 'package:material_ui/material_ui.dart';

import '../app.dart';
import '../core/theme.dart';

/// One child, from the seat they sit in.
///
/// The roster's own place to edit a child is the seat: a teacher looks at the
/// chart, finds the name, and wants to act on that child. Taking them off the
/// list is here rather than in a settings list, and it is never one tap: the
/// sheet says what stays behind before anything moves.
Future<void> showStudentSheet(BuildContext context, {required String name}) async {
  final c = AppScope.of(context);
  final arabic = c.arabic;
  final p = Palette.of(c.spec, Theme.of(context).brightness);
  final lines = c.registerLinesFor(name);
  final note = c.seatNote(name);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => Padding(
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
            name,
            style: Theme.of(sheetContext).textTheme.titleMedium,
          ),
          if (note.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(
              note,
              style: TextStyle(
                fontSize: 12,
                color: p.ink.withValues(alpha: 0.6),
              ),
            ),
          ],
          const SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: () async {
              final sure = await _confirmLeaving(
                sheetContext,
                name: name,
                lines: lines,
                arabic: arabic,
              );
              if (!sure) return;
              await c.removeFromRoster(name);
              if (sheetContext.mounted) Navigator.of(sheetContext).pop();
            },
            icon: const Icon(Icons.person_off_outlined, size: 18),
            label: Text(arabic ? 'أزل من قائمة الصف' : 'Take off the class list'),
          ),
          const SizedBox(height: 4),
          Text(
            arabic
                ? 'يُحفظ سجله: الأيام التي حضر فيها تبقى كما هي، ويمكن إعادته في أي وقت.'
                : 'Their record stays: the days they were in the room are kept, and they can be put back at any time.',
            style: TextStyle(
              fontSize: 11,
              height: 1.35,
              color: p.ink.withValues(alpha: 0.55),
            ),
          ),
          const SizedBox(height: 10),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: Text(arabic ? 'إغلاق' : 'Close'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The question that makes taking a child off the list a decision.
Future<bool> _confirmLeaving(
  BuildContext context, {
  required String name,
  required int lines,
  required bool arabic,
}) async {
  final answer = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(
        arabic ? 'إزالة $name من قائمة الصف؟' : 'Take $name off the class list?',
      ),
      content: Text(
        arabic
            ? '$name يخرج من القائمة الآن، ولن يُطلب في سجل الغد. سجله يبقى: ${_arLinesKept(lines)}، والأيام التي حضر فيها تبقى في السجل، ويمكن إعادته متى شئت.'
            : '$name comes off the list now, and tomorrow\'s register will not ask for them. Their record stays: ${lines == 1 ? '1 line' : '$lines lines'} keep their place, the days they were in the room stay in the register, and you can put them back whenever you want.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(arabic ? 'إلغاء' : 'Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(arabic ? 'أزل من القائمة' : 'Take off the list'),
        ),
      ],
    ),
  );
  return answer == true;
}

/// The children who have left, with the way back.
///
/// Putting a child back is the same row with the day it left taken off it: the
/// register was never touched, so there is nothing to re-enter.
Future<void> showLeftStudentsSheet(BuildContext context) async {
  final c = AppScope.of(context);
  final arabic = c.arabic;
  final p = Palette.of(c.spec, Theme.of(context).brightness);

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheet) {
        final left = c.leftNames;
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
                arabic ? 'من غادر الصف' : 'Children who left',
                style: Theme.of(sheetContext).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(
                arabic
                    ? 'سجلاتهم محفوظة. الإعادة تُرجعهم إلى القائمة كما كانوا، ولا تحتاج إلى إدخال أي شيء من جديد.'
                    : 'Their records are kept. Putting one back returns them to the list as they were, with nothing to re-enter.',
                style: TextStyle(
                  fontSize: 12,
                  color: p.ink.withValues(alpha: 0.6),
                ),
              ),
              const SizedBox(height: 10),
              if (left.isEmpty)
                Text(
                  arabic ? 'لا أحد غادر القائمة' : 'Nobody has left the list',
                  style: TextStyle(
                    fontSize: 13,
                    color: p.ink.withValues(alpha: 0.6),
                  ),
                ),
              for (final name in left)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              name,
                              style: const TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              arabic
                                  ? '${_arLines(c.registerLinesFor(name))} في السجل'
                                  : '${c.registerLinesFor(name)} in the register',
                              style: TextStyle(
                                fontSize: 11,
                                color: p.ink.withValues(alpha: 0.55),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () async {
                          await c.restoreToRoster(name);
                          setSheet(() {});
                        },
                        child: Text(arabic ? 'أعده إلى القائمة' : 'Put back'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton(
                  onPressed: () => Navigator.of(sheetContext).pop(),
                  child: Text(arabic ? 'إغلاق' : 'Close'),
                ),
              ),
            ],
          ),
        );
      },
    ),
  );
}

/// The lines that stay, with the adjective agreeing with the count: "سطران
/// محفوظان", not "سطران محفوظة".
String _arLinesKept(int n) {
  if (n == 0) return 'لا سطور محفوظة';
  if (n == 1) return 'سطر واحد محفوظ';
  if (n == 2) return 'سطران محفوظان';
  if (n >= 3 && n <= 10) return '$n أسطر محفوظة';
  return '$n سطراً محفوظاً';
}

String _arLines(int n) {
  if (n == 0) return 'لا سطور';
  if (n == 1) return 'سطر واحد';
  if (n == 2) return 'سطران';
  if (n >= 3 && n <= 10) return '$n أسطر';
  return '$n سطراً';
}
