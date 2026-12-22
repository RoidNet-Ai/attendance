import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../data/spec.dart';
import '../data/store.dart';
import '../core/clock.dart' as clock;
import '../core/l10n.dart';

/// A report is a plain file on the phone: nothing is uploaded, nothing needs an
/// account, and the numbers on it are the numbers the app computed.
/// The CSV body, as text, before it is written anywhere.
///
/// One column per field the spec declares, and nothing else: a key on a record
/// that the spec does not name - a photo path, an internal id - never reaches
/// the file. That is what keeps an export from carrying something the app is
/// careful about, and it is asserted in the photo store's test.
String csvText(AppController c, List<Map<String, dynamic>> records) {
  final fields = c.spec.fields;
  final buffer = StringBuffer();
  buffer.write('date,title');
  for (final field in fields) {
    buffer.write(',${_csv(field.id)}');
  }
  buffer.write('\n');
  for (final record in records) {
    final date = parseDate(record[c.spec.record.dateField]);
    buffer.write(_csv(date == null ? '' : isoDate(date)));
    buffer.write(',${_csv('${record[c.spec.record.titleField] ?? ''}')}');
    for (final field in fields) {
      buffer.write(',${_csv('${record[field.id] ?? ''}')}');
    }
    buffer.write('\n');
  }
  return buffer.toString();
}

Future<File?> buildCsvReport(
  AppController c,
  List<Map<String, dynamic>> records,
) async {
  try {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, '${c.spec.id}-records.csv'));
    await file.writeAsString(csvText(c, records));
    return file;
  } catch (_) {
    return null;
  }
}

String _csv(String value) {
  final needsQuotes = value.contains(',') || value.contains('"') || value.contains('\n');
  final escaped = value.replaceAll('"', '""');
  return needsQuotes ? '"$escaped"' : escaped;
}

Future<File?> buildPdfReport(
  AppController c,
  List<Map<String, dynamic>> records,
) async {
  try {
    final arabic = c.arabic;
    final s = c.strings;
    final baseData = await rootBundle
        .load(arabic ? 'assets/fonts/almarai/Almarai-Regular.ttf' : 'assets/fonts/noto/NotoSans-Regular.ttf');
    final boldData = await rootBundle
        .load(arabic ? 'assets/fonts/almarai/Almarai-Bold.ttf' : 'assets/fonts/noto/NotoSans-Bold.ttf');
    final base = pw.Font.ttf(baseData);
    final bold = pw.Font.ttf(boldData);

    final doc = pw.Document(
      theme: pw.ThemeData.withFont(base: base, bold: bold),
    );

    final fields = c.spec.fields
        .where((f) => !f.isPhoto)
        .take(5)
        .toList();
    final total = records.fold<num>(0, (sum, r) => sum + c.amountOf(r));

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: arabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(c.spec.name(arabic),
                    style: pw.TextStyle(font: bold, fontSize: 20)),
                pw.SizedBox(height: 4),
                pw.Text(
                  '${s.t('tabRecords')} · ${clock.now().toIso8601String().substring(0, 10)}',
                  style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: [
              c.spec.record.one(arabic),
              for (final field in fields) field.label(arabic),
              if (c.spec.record.amountField.isNotEmpty) s.t('total'),
            ],
            data: [
              for (final record in records)
                [
                  '${record[c.spec.record.titleField] ?? ''}',
                  for (final field in fields) '${record[field.id] ?? ''}',
                  if (c.spec.record.amountField.isNotEmpty)
                    formatAmount(c.amountOf(record), c.currency),
                ],
            ],
            headerStyle: pw.TextStyle(font: bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          ),
          pw.SizedBox(height: 10),
          if (c.spec.record.amountField.isNotEmpty)
            pw.Text(
              '${s.t('total')}: ${formatAmount(total, c.currency)}',
              style: pw.TextStyle(font: bold, fontSize: 12),
            ),
          pw.SizedBox(height: 6),
          pw.Text(
            s.t('privacyBody'),
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, '${c.spec.id}-records.pdf'));
    await file.writeAsBytes(await doc.save());
    return file;
  } catch (_) {
    return null;
  }
}


/// The rows of the class record, as text: one row per student with the seat,
/// the register counted by outcome, the number of marks and the average. Split
/// out from the PDF so the numbers can be tested without a document, because a
/// figure on a report a teacher hands over is the one thing that must not be
/// wrong.
List<Map<String, String>> classRecordRows(AppController c) {
  final roster = c.rosterStore;
  if (roster == null) return const [];
  // Every child the roster has ever held, because this sheet is the record of
  // the term and a child who left was in the room for part of it. The ones who
  // left carry a marker, so the sheet does not claim they are still in class.
  final students = c
      .extraRecordsOf(roster.id)
      .where((r) => '${r[roster.personField] ?? ''}'.trim().isNotEmpty)
      .toList();
  ExtraStoreSpec? marks;
  for (final s in c.spec.extraStores) {
    if (s.id == 'marks') marks = s;
  }
  final markRows =
      marks == null ? <Map<String, dynamic>>[] : c.extraRecordsOf(marks.id);

  // The register counted per child, not per spelling: a register line written in
  // the other language, or with the marks a keyboard adds for free, belongs to
  // the same child as the roster row it names.
  final counts = <String, Map<String, int>>{};
  for (final r in c.records) {
    final name = '${r[c.spec.record.titleField] ?? ''}'.trim();
    if (name.isEmpty) continue;
    final status = '${r['status'] ?? ''}'.trim();
    if (status.isEmpty) continue;
    final row = counts.putIfAbsent(c.nameKey(name), () => <String, int>{});
    row[status] = (row[status] ?? 0) + 1;
  }

  List<Map<String, dynamic>> marksFor(String id, String name) => [
        for (final m in markRows)
          if ('${m['studentId'] ?? ''}'.trim().isNotEmpty
              ? '${m['studentId']}'.trim() == id
              : c.nameKey('${m['student'] ?? ''}') == c.nameKey(name))
            m,
      ];

  students.sort((a, b) {
    final ar = int.tryParse('${a['row'] ?? ''}') ?? 99;
    final br = int.tryParse('${b['row'] ?? ''}') ?? 99;
    if (ar != br) return ar.compareTo(br);
    final as = int.tryParse('${a['seat'] ?? ''}') ?? 99;
    final bs = int.tryParse('${b['seat'] ?? ''}') ?? 99;
    if (as != bs) return as.compareTo(bs);
    return '${a[roster.personField]}'.compareTo('${b[roster.personField]}');
  });

  return [
    for (final student in students)
      () {
        final id = '${student['id']}';
        final name = '${student[roster.personField]}'.trim();
        final row = counts[c.nameKey(name)] ?? const <String, int>{};
        final mine = marksFor(id, name);
        var score = 0.0;
        var outOf = 0.0;
        for (final m in mine) {
          final v = m['score'];
          final o = m['outOf'];
          score += v is num ? v.toDouble() : 0;
          outOf += o is num ? o.toDouble() : 0;
        }
        final left = !c.isOnRoster(student);
        return <String, String>{
          'name': left
              ? '$name (${c.arabic ? 'غادر' : 'left'})'
              : name,
          'row': '${student['row'] ?? ''}',
          'seat': '${student['seat'] ?? ''}',
          'present': '${row['present'] ?? 0}',
          'late': '${row['late'] ?? 0}',
          'absent': '${row['absent'] ?? 0}',
          'marks': '${mine.length}',
          'average':
              outOf <= 0 ? '' : '${(score / outOf * 100).toStringAsFixed(0)}%',
        };
      }(),
  ];
}

/// The class record: one sheet a teacher can hand to a head of department, a
/// cover teacher or a parent evening. One row per student, drawn from the three
/// tools the app keeps - the seat, the register, the marks - in a file that
/// leaves the phone.
Future<File?> buildClassRecord(AppController c, {Directory? into}) async {
  try {
    final arabic = c.arabic;
    final rows = classRecordRows(c);
    if (rows.isEmpty) return null;

    final baseData = await rootBundle.load(arabic
        ? 'assets/fonts/almarai/Almarai-Regular.ttf'
        : 'assets/fonts/noto/NotoSans-Regular.ttf');
    final boldData = await rootBundle.load(arabic
        ? 'assets/fonts/almarai/Almarai-Bold.ttf'
        : 'assets/fonts/noto/NotoSans-Bold.ttf');
    final base = pw.Font.ttf(baseData);
    final bold = pw.Font.ttf(boldData);
    final doc = pw.Document(theme: pw.ThemeData.withFont(base: base, bold: bold));

    String label(String en, String ar) => arabic ? ar : en;

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        textDirection: arabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(c.spec.name(arabic),
                    style: pw.TextStyle(font: bold, fontSize: 20)),
                pw.SizedBox(height: 4),
                pw.Text(
                  // A localised date, not an ISO string: inside a right-to-left
                  // paragraph an ISO date prints its parts in reverse order.
                  '${label('Class record', 'سجل الصف')} · '
                  '${formatDate(clock.now(), arabic)}',
                  style:
                      const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 8),
          pw.TableHelper.fromTextArray(
            headers: [
              label('Student', 'الطالب'),
              label('Row', 'الصف'),
              label('Seat', 'المقعد'),
              label('Present', 'حاضر'),
              label('Late', 'متأخر'),
              label('Absent', 'غائب'),
              label('Marks', 'الدرجات'),
              label('Average', 'المعدل'),
            ],
            data: [
              for (final row in rows)
                [
                  row['name']!,
                  row['row']!,
                  row['seat']!,
                  row['present']!,
                  row['late']!,
                  row['absent']!,
                  row['marks']!,
                  row['average']!,
                ],
            ],
            headerStyle: pw.TextStyle(font: bold, fontSize: 10),
            cellStyle: const pw.TextStyle(fontSize: 9),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey200),
          ),
          pw.SizedBox(height: 10),
          pw.Text(
            label(
              'One row per student: the seat they sit in, their register counted by outcome, and their marks with the average of what has been marked.',
              'سطر لكل طالب: مقعده، وسجله محسوباً بالنتيجة، ودرجاته مع معدل ما صُحّح.',
            ),
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey600),
          ),
        ],
      ),
    );

    final dir = into ?? await getTemporaryDirectory();
    final file = File(p.join(dir.path, '${c.spec.id}-class-record.pdf'));
    await file.writeAsBytes(await doc.save());
    return file;
  } catch (_) {
    return null;
  }
}

/// Seat cards: one card per student, four to a row, for printing and cutting.
/// A seating screen that cannot leave the phone is not a seating plan a teacher
/// can use, so the cards carry the name, the class, and the row and seat the
/// grid shows, and nothing else.
Future<File?> buildSeatCards(AppController c, String storeId, {Directory? into}) async {
  try {
    final arabic = c.arabic;
    final store = c.extraStore(storeId);
    if (store == null) return null;
    final rows = c.extraRecordsOf(storeId).where((r) {
      final name = '${r[store.record.titleField] ?? ''}'.trim();
      return name.isNotEmpty;
    }).toList();
    if (rows.isEmpty) return null;
    rows.sort((a, b) {
      final ar = int.tryParse('${a['row'] ?? ''}') ?? 0;
      final br = int.tryParse('${b['row'] ?? ''}') ?? 0;
      if (ar != br) return ar.compareTo(br);
      final as = int.tryParse('${a['seat'] ?? ''}') ?? 0;
      final bs = int.tryParse('${b['seat'] ?? ''}') ?? 0;
      return as.compareTo(bs);
    });

    final baseData = await rootBundle.load(arabic
        ? 'assets/fonts/almarai/Almarai-Regular.ttf'
        : 'assets/fonts/noto/NotoSans-Regular.ttf');
    final boldData = await rootBundle.load(arabic
        ? 'assets/fonts/almarai/Almarai-Bold.ttf'
        : 'assets/fonts/noto/NotoSans-Bold.ttf');
    final base = pw.Font.ttf(baseData);
    final bold = pw.Font.ttf(boldData);
    final doc = pw.Document(theme: pw.ThemeData.withFont(base: base, bold: bold));

    // Rows of desks stay whole: a teacher cuts along rows, so a row that starts
    // on one sheet and ends on the next is a row cut in half. Pages are laid out
    // here rather than left to the widget tree, because a Wrap will happily
    // break in the middle of a row and no line length fixes that for a room with
    // three seats or five.
    const perLine = 4;
    const cardWidth = 110.0;
    const gap = 6.0;
    const lineHeight = 60.0 + gap;
    const usableHeight = 842.0 - 72.0 - 46.0; // A4 minus margins and the header
    final linesPerPage = (usableHeight / lineHeight).floor();

    final rowsByDesk = <String, List<Map<String, dynamic>>>{};
    for (final r in rows) {
      rowsByDesk.putIfAbsent('${r['row'] ?? ''}', () => []).add(r);
    }
    final pages = <List<List<Map<String, dynamic>>>>[];
    var current = <List<Map<String, dynamic>>>[];
    var used = 0;
    for (final group in rowsByDesk.values) {
      final needs = (group.length / perLine).ceil();
      if (used + needs > linesPerPage && current.isNotEmpty) {
        pages.add(current);
        current = [];
        used = 0;
      }
      current.add(group);
      used += needs;
    }
    if (current.isNotEmpty) pages.add(current);

    for (var i = 0; i < pages.length; i++) {
      final pageRows = pages[i];
      doc.addPage(
        pw.Page(
          pageFormat: PdfPageFormat.a4,
          build: (context) => pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              if (i == 0) ...[
                pw.Text(
                  c.spec.name(arabic),
                  style: pw.TextStyle(font: bold, fontSize: 18),
                ),
                pw.SizedBox(height: 2),
              ],
              pw.Text(
                countedNoun(arabic, 'cardsCount', rows.length),
                style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
              ),
              pw.SizedBox(height: 10),
              for (final group in pageRows) ...[
                pw.SizedBox(
                  width: perLine * cardWidth + (perLine - 1) * gap,
                  child: pw.Wrap(
                    spacing: gap,
                    runSpacing: gap,
                    children: [
                      for (final r in group)
                        pw.Container(
                          width: cardWidth,
                          height: 60,
                          padding: const pw.EdgeInsets.all(8),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.grey500, width: 0.8),
                            borderRadius: pw.BorderRadius.circular(6),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                '${r[store.record.titleField] ?? ''}',
                                style: pw.TextStyle(font: bold, fontSize: 11),
                              ),
                              pw.Spacer(),
                              pw.Text(
                                arabic
                                    ? 'الصف ${r['row'] ?? ''} · المقعد ${r['seat'] ?? ''}'
                                    : 'Row ${r['row'] ?? ''} · Seat ${r['seat'] ?? ''}',
                                style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                pw.SizedBox(height: gap),
              ],
            ],
          ),
        ),
      );
    }

    // A caller may name the directory; the app leaves it to the temporary one.
    final dir = into ?? await getTemporaryDirectory();
    final file = File(p.join(dir.path, '${c.spec.id}-seat-cards.pdf'));
    await file.writeAsBytes(await doc.save());
    return file;
  } catch (_) {
    return null;
  }
}

Future<File> backupFile(AppController c) async {
  final dir = await getTemporaryDirectory();
  final file = File(p.join(dir.path, '${c.spec.id}-backup.json'));
  await file.writeAsString(c.backupJson());
  return file;
}

Future<void> shareFile(File file, {required String subject}) async {
  await SharePlus.instance.share(
    ShareParams(files: [XFile(file.path)], subject: subject),
  );
}
