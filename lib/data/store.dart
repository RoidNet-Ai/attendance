import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart' show ByteData, rootBundle;
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/l10n.dart';
import 'spec.dart';
import '../core/clock.dart' as clock;

const Map<String, String> currencySymbols = {
  'USD': r'$',
  'EUR': '€',
  'GBP': '£',
  'TRY': '₺',
  'SAR': 'SAR ',
  'AED': 'AED ',
  'QAR': 'QAR ',
  'KWD': 'KWD ',
  'BHD': 'BHD ',
  'OMR': 'OMR ',
  'JOD': 'JOD ',
  'EGP': 'EGP ',
  'IQD': 'IQD ',
  'SYP': 'SYP ',
  'LBP': 'LBP ',
  'LYD': 'LYD ',
  'TND': 'TND ',
  'DZD': 'DZD ',
  'MAD': 'MAD ',
  'CAD': r'CA$',
  'AUD': r'A$',
  'INR': '₹',
  'PKR': 'PKR ',
  'MYR': 'RM ',
  'IDR': 'IDR ',
  'NGN': 'NGN ',
  'ZAR': 'ZAR ',
};

const List<String> currencyList = [
  'USD', 'EUR', 'GBP', 'TRY', 'SAR', 'AED', 'QAR', 'KWD', 'BHD', 'OMR',
  'JOD', 'EGP', 'IQD', 'SYP', 'LBP', 'LYD', 'TND', 'DZD', 'MAD', 'CAD',
  'AUD', 'INR', 'PKR', 'MYR', 'IDR', 'NGN', 'ZAR',
];

String groupDigits(String digits) {
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(',');
    buffer.write(digits[i]);
  }
  return buffer.toString();
}

String formatAmount(num value, String currency) {
  final negative = value < 0;
  final abs = value.abs().toDouble();
  final fixed = abs == abs.roundToDouble()
      ? abs.toStringAsFixed(0)
      : abs.toStringAsFixed(2);
  final parts = fixed.split('.');
  final body = parts.length > 1
      ? '${groupDigits(parts[0])}.${parts[1]}'
      : groupDigits(parts[0]);
  final symbol = currencySymbols[currency] ?? '$currency ';
  return '${negative ? '-' : ''}$symbol$body';
}

const List<String> _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

const List<String> _monthsAr = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

String formatDate(DateTime date, bool arabic) {
  final months = arabic ? _monthsAr : _monthsEn;
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String isoDate(DateTime date) {
  final m = date.month.toString().padLeft(2, '0');
  final d = date.day.toString().padLeft(2, '0');
  return '${date.year}-$m-$d';
}

/// Example dates are written relative to the day the app is first opened
/// ("@today", "@monday+2"), so a seeded set always lands in the current week
/// rather than going stale on the day the spec was written. A card that
/// reserves height and shows nothing is the empty screen the examples exist to
/// prevent.

/// The week starts on Sunday, in one place. A week strip, the day cards above it
/// and the "this week" counter all read this, so they cannot disagree about
/// which day the week begins on.
const int weekStartsOn = DateTime.sunday;

/// The first day of the week that contains [day], at midnight.
DateTime weekStart(DateTime day) {
  final d = DateTime(day.year, day.month, day.day);
  return d.subtract(Duration(days: d.weekday % 7));
}

/// A day's column in a Sunday-first week: Sunday is 0, Saturday is 6.
int weekDayIndex(DateTime day) => day.weekday % 7;

String resolveExampleDate(String token) {
  final now = clock.now();
  final today = DateTime(now.year, now.month, now.day);
  var base = today;
  var rest = token.substring(1);
  if (rest.startsWith('monday')) {
    // The token names Monday, so this stays Monday even though the app's week
    // now starts on Sunday: a seed that says @monday means that weekday, not
    // "the first day of the week".
    base = today.subtract(Duration(days: today.weekday - 1));
    rest = rest.substring('monday'.length);
  } else if (rest.startsWith('today')) {
    rest = rest.substring('today'.length);
  } else {
    return token;
  }
  if (rest.isEmpty) return isoDate(base);
  // The offset is already signed ("+2", "-9"); parsing it as written keeps the
  // sign in one place instead of multiplying it by a second one.
  final n = int.tryParse(rest.replaceAll('+', ''));
  if (n == null) return isoDate(base);
  return isoDate(base.add(Duration(days: n)));
}

/// How much of the term's weight is already graded and how much is still to
/// come, counting each assignment once however many students sit it.
({double decided, double remaining}) termWeightSplit(
  List<Map<String, dynamic>> records, {
  String assignmentField = 'assignment',
  String weightField = 'weight',
  String scoreField = 'score',
  String gradedField = 'graded',
}) {
  final weightByAssignment = <String, double>{};
  final graded = <String, bool>{};
  for (final r in records) {
    final w = (r[weightField] is num)
        ? (r[weightField] as num).toDouble()
        : double.tryParse('${r[weightField] ?? ''}') ?? 0;
    if (w <= 0) continue;
    final name = '${r[assignmentField] ?? ''}'.trim();
    final key = name.isEmpty ? '${r['id']}' : name;
    weightByAssignment[key] = w;
    final marked = r[gradedField] == true ||
        (r[scoreField] != null && '${r[scoreField]}'.trim().isNotEmpty);
    graded[key] = (graded[key] ?? false) || marked;
  }
  var decided = 0.0;
  var total = 0.0;
  weightByAssignment.forEach((key, w) {
    total += w;
    if (graded[key] == true) decided += w;
  });
  return (decided: decided, remaining: total - decided);
}

DateTime? parseDate(Object? value) {
  if (value is String && value.isNotEmpty) return DateTime.tryParse(value);
  return null;
}


/// An example record is seeded in the language the app is in, so an Arabic
/// screen never carries English mock data. A field value may be a map with
/// 'en' and 'ar'; anything else is used as it stands.
Map<String, dynamic> localizeExample(Map<String, dynamic> e, bool arabic) {
    final out = <String, dynamic>{};
    e.forEach((k, v) {
      var value = v;
      if (v is Map && (v.containsKey('en') || v.containsKey('ar'))) {
        value = arabic ? (v['ar'] ?? v['en']) : (v['en'] ?? v['ar']);
      }
      out[k] = value is String && value.startsWith('@')
          ? resolveExampleDate(value)
          : value;
    });
    return out;
  }

/// A name as the roster compares it: trimmed, single-spaced, case-folded, and
/// with the Arabic marks a keyboard adds for free taken out.
///
/// The rule a teacher can read: a child is the same child if the name matches,
/// whichever language the roster and the register happen to be in. Strings
/// compared raw do not do that, and the cost is a roster that counts the same
/// child twice.
String rosterKey(String name) {
  var s = name.trim().replaceAll(RegExp(r'\s+'), ' ').toLowerCase();
  // Harakat and the tatweel are decoration on the same letters.
  s = s.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
  return s;
}

/// The letters Arabic writes two ways in a name.
///
/// A roster holding علي and على holds one child twice: the two differ by one
/// letter that every reader reads the same way. The hamza forms, the two ya and
/// the ta marbuta against ha are folded the same way, so the app can put the
/// pair in front of the teacher instead of seating the same child twice.
String foldName(String name) {
  var s = rosterKey(name);
  const folds = {
    '\u0623': '\u0627', // أ
    '\u0625': '\u0627', // إ
    '\u0622': '\u0627', // آ
    '\u0671': '\u0627', // ٱ
    '\u0649': '\u064A', // ى
    '\u0626': '\u064A', // ئ
    '\u0624': '\u0648', // ؤ
    '\u0629': '\u0647', // ة
  };
  for (final e in folds.entries) {
    s = s.replaceAll(e.key, e.value);
  }
  return s;
}

/// The names this app itself knows in two languages.
///
/// The seed names are the only pairs the app can honestly call one child: the
/// spec writes "Ali Hassan" and "علي حسن" as the two sides of one row, so a
/// roster holding one form and a register holding the other hold one child.
/// Nothing here translates a name the app was never given in both languages:
/// two spellings of a teacher's own name that the spec does not pair stay two
/// children, and the merge sheet is where she says they are one. Guessing would
/// be the app deciding that two children are one person, which is the failure
/// this key exists to prevent.
class NameBook {
  NameBook._(this._root);

  /// Folded spelling -> the folded spelling every form of that name shares.
  final Map<String, String> _root;

  /// Built from every name the spec writes in both languages, across the
  /// register's examples and each store's: a roster seeded in one language and
  /// a register seeded in the other are the same class, and the app is the one
  /// that wrote both.
  factory NameBook.fromSpec(AppSpec spec) {
    final root = <String, String>{};

    String find(String x) {
      var r = x;
      while (root[r] != null && root[r] != r) {
        r = root[r]!;
      }
      // Path compression, so a long chain costs once.
      var walk = x;
      while (walk != r) {
        final next = root[walk]!;
        root[walk] = r;
        walk = next;
      }
      return r;
    }

    void union(String a, String b) {
      final ra = find(a);
      final rb = find(b);
      if (ra == rb) return;
      // The smaller spelling wins, so the key does not depend on the order the
      // spec happens to list the forms in.
      if (ra.compareTo(rb) <= 0) {
        root[rb] = ra;
      } else {
        root[ra] = rb;
      }
    }

    void take(Object? value) {
      if (value is! Map) return;
      final forms = [
        for (final v in value.values)
          if (v is String && v.trim().isNotEmpty) foldName(v),
      ];
      if (forms.length < 2) return;
      for (final form in forms) {
        root.putIfAbsent(form, () => form);
      }
      for (final form in forms.skip(1)) {
        union(forms.first, form);
      }
    }

    for (final e in spec.examples) {
      take(e[spec.record.titleField]);
    }
    for (final store in spec.extraStores) {
      for (final e in store.examples) {
        take(e[store.personField]);
      }
    }
    return NameBook._(root);
  }

  /// The key two spellings of one name share: the normalised name, resolved
  /// through the spec's bilingual pairs when the app knows the name in both.
  String key(String name) {
    final folded = foldName(name);
    var r = folded;
    while (_root[r] != null && _root[r] != r) {
      r = _root[r]!;
    }
    return r;
  }

  /// Whether two spellings name the same child, as far as the app can know.
  bool same(String a, String b) => key(a) == key(b);
}

int _asInt(Object? v) {
  if (v is int) return v;
  if (v is num) return v.toInt();
  return int.tryParse('${v ?? ''}'.trim()) ?? 0;
}

/// Two roster names that may be one child.
class DuplicatePair {
  const DuplicatePair(this.a, this.b, {required this.sure});

  final String a;
  final String b;

  /// True when the two are the same once the letters Arabic writes two ways are
  /// folded: no judgement is needed to see it. False when one is a first name
  /// and the other starts with it, which is offered and never assumed, because
  /// a class can hold two Mariams.
  final bool sure;

  String get key => keyFor(a, b);

  static String keyFor(String a, String b) {
    final x = foldName(a);
    final y = foldName(b);
    return x.compareTo(y) <= 0 ? '$x|$y' : '$y|$x';
  }
}

class AppController extends ChangeNotifier {
  AppController._(this.spec, this.content, this._prefs) {
    _stringsEn = L('en', {...baseStrings['en']!, ...?spec.strings['en']});
    _stringsAr = L('ar', {...baseStrings['ar']!, ...?spec.strings['ar']});
  }

  final AppSpec spec;
  final ContentPack content;
  final SharedPreferences _prefs;

  late final L _stringsEn;
  late final L _stringsAr;

  /// One child, one name. Every comparison in the app asks this book rather
  /// than the raw string, so the migration, the paste, the merge sheet and the
  /// counts cannot disagree about who is who.
  late final NameBook names = NameBook.fromSpec(spec);

  /// The key two spellings of one name share (see [NameBook]).
  String nameKey(String name) => names.key(name);

  String language = 'system';
  String currency = 'USD';
  List<Map<String, dynamic>> records = [];

  /// True while the records on screen are the spec's examples. Every surface
  /// shows a marker while this holds, so example data can never be mistaken
  /// for the user's own.
  bool examplesActive = false;

  /// The app's other record collections, by store id. Empty for every app that
  /// declares none, which is most of them.
  final Map<String, List<Map<String, dynamic>>> extraRecords = {};

  /// True while a store still shows the spec's examples, so the same marker
  /// that guards the primary set guards these.
  final Map<String, bool> extraExamplesActive = {};
  Map<String, bool> taskState = {};

  static Future<AppController> load() async {
    // Read the bytes and decode them here rather than through loadString: on a
    // string over 50 KB that path hands the decode to a compute() isolate, and
    // in a widget test the isolate never answers, so the app never opens. The
    // bytes path is the same data with no isolate in it.
    final specJson = jsonDecode(_decodeAsset(await rootBundle.load('assets/spec.json')));
    final contentJson =
        jsonDecode(_decodeAsset(await rootBundle.load('assets/content.json')));
    final prefs = await SharedPreferences.getInstance();
    final controller = AppController._(
      AppSpec.fromJson((specJson as Map).cast<String, dynamic>()),
      ContentPack.fromJson((contentJson as Map).cast<String, dynamic>()),
      prefs,
    );
    controller.language = prefs.getString('language') ?? 'system';
    controller.rewardBonus = prefs.getInt('reward_bonus') ?? 0;
    controller.currency = prefs.getString('currency') ?? controller.spec.defaultCurrency;
    controller.records = controller._decodeRecords(prefs.getString('records'));
    controller.taskState = controller._decodeTasks(prefs.getString('tasks'));
    await controller._migrateTaskKeys(prefs);
    final seeded = prefs.getBool('examples_seeded') ?? false;
    if (!seeded && controller.spec.examples.isNotEmpty) {
      controller.records = controller.spec.examples
          .map((e) => localizeExample(e, controller.arabic))
          .toList();
      controller.examplesActive = true;
      await prefs.setBool('examples_seeded', true);
    }
    for (final store in controller.spec.extraStores) {
      final saved = controller._decodeRecords(prefs.getString('records_${store.id}'));
      if (saved.isNotEmpty) {
        controller.extraRecords[store.id] = saved;
        continue;
      }
      // The flag is what says "this store has been seeded". Without it an
      // empty store is re-seeded with the examples every time the app opens,
      // so a teacher who cleared her roster finds eight strange children in it
      // the next morning.
      final seeded = prefs.getBool('extra_seeded_${store.id}') ?? false;
      if (store.examples.isEmpty || seeded) {
        controller.extraRecords[store.id] = [];
        continue;
      }
      controller.extraRecords[store.id] = store.examples
          .map((e) => localizeExample(e, controller.arabic))
          .toList();
      controller.extraExamplesActive[store.id] = true;
      await prefs.setBool('extra_seeded_${store.id}', true);
    }
    // An app that gains a roster after people have used it already holds
    // registers written without one. Those rows name a child in a text field,
    // and a roster that ignores them orphans every class the teacher has
    // already taken. So the names on existing records become roster rows, once,
    // before any screen reads either.
    await controller._migrateRegisterIntoRoster(prefs);
    return controller;
  }

  static String _decodeAsset(ByteData data) => utf8.decode(
        data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      );

  List<Map<String, dynamic>> _decodeRecords(String? raw) {
    if (raw == null || raw.isEmpty) return [];
    try {
      final data = jsonDecode(raw);
      if (data is List) {
        return data
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
    } catch (_) {
      // A corrupt store must not stop the app from opening.
    }
    return [];
  }

  Map<String, bool> _decodeTasks(String? raw) {
    if (raw == null || raw.isEmpty) return {};
    try {
      final data = jsonDecode(raw);
      if (data is Map) {
        return data.map((k, v) => MapEntry(k.toString(), v == true));
      }
    } catch (_) {
      // Same: an unreadable progress map is an empty one.
    }
    return {};
  }

  String get resolvedLanguage {
    if (language == 'en' || language == 'ar') return language;
    return ui.PlatformDispatcher.instance.locale.languageCode == 'ar' ? 'ar' : 'en';
  }

  bool get arabic => resolvedLanguage == 'ar';

  L get strings => arabic ? _stringsAr : _stringsEn;

  Future<void> setLanguage(String value) async {
    language = value;
    await _prefs.setString('language', value);
    // Examples are the spec's words, not the user's, so a language switch
    // re-seeds them in the new language rather than leaving English rows on an
    // Arabic screen. Rows the user added are untouched: this only runs while the
    // example set is still the example set.
    if (examplesActive) {
      records = spec.examples
          .map((e) => localizeExample(e, arabic))
          .toList();
    }
    for (final store in spec.extraStores) {
      if (extraExamplesActive[store.id] == true) {
        extraRecords[store.id] = store.examples
            .map((e) => localizeExample(e, arabic))
            .toList();
      }
    }
    notifyListeners();
  }

  Future<void> setCurrency(String value) async {
    currency = value;
    await _prefs.setString('currency', value);
    notifyListeners();
  }

  // Records ---------------------------------------------------------------

  List<Map<String, dynamic>> get sortedRecords {
    final list = [...records];
    final dateField = spec.record.dateField;
    list.sort((a, b) {
      final da = parseDate(a[dateField]) ?? DateTime(1970);
      final db = parseDate(b[dateField]) ?? DateTime(1970);
      final cmp = db.compareTo(da);
      if (cmp != 0) return cmp;
      return '${b['createdAt']}'.compareTo('${a['createdAt']}');
    });
    return list;
  }

  bool isDone(Map<String, dynamic> record) {
    final field = spec.record.doneField;
    if (field.isEmpty) return false;
    return record[field] == true;
  }

  num amountOf(Map<String, dynamic> record) {
    final value = record[spec.record.amountField];
    if (value is num) return value;
    if (value is String) return num.tryParse(value) ?? 0;
    return 0;
  }

  num totalAll() => records.fold<num>(0, (sum, r) => sum + amountOf(r));

  num totalThisMonth() {
    final now = clock.now();
    return records.where((r) {
      final date = parseDate(r[spec.record.dateField]);
      return date != null && date.year == now.year && date.month == now.month;
    }).fold<num>(0, (sum, r) => sum + amountOf(r));
  }

  num totalThisYear() {
    final now = clock.now();
    return records.where((r) {
      final date = parseDate(r[spec.record.dateField]);
      return date != null && date.year == now.year;
    }).fold<num>(0, (sum, r) => sum + amountOf(r));
  }

  List<Map<String, dynamic>> upcoming({int days = 45}) {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    final limit = today.add(Duration(days: days));
    final list = records.where((r) {
      final date = parseDate(r[spec.record.dateField]);
      if (date == null) return false;
      final day = DateTime(date.year, date.month, date.day);
      return !day.isBefore(today) && !day.isAfter(limit);
    }).toList();
    list.sort((a, b) {
      final da = parseDate(a[spec.record.dateField])!;
      final db = parseDate(b[spec.record.dateField])!;
      return da.compareTo(db);
    });
    return list;
  }

  /// Records whose date falls in the current Monday-to-Sunday week, past days
  /// included: a week counter that only looks forward reads 0 on a screen full
  /// of this week's work.
  int countThisWeek() {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    final first = weekStart(today);
    final last = first.add(const Duration(days: 6));
    return records.where((r) {
      final date = parseDate(r[spec.record.dateField]);
      if (date == null) return false;
      final day = DateTime(date.year, date.month, date.day);
      return !day.isBefore(first) && !day.isAfter(last);
    }).length;
  }

  int overdueCount() {
    final now = clock.now();
    final today = DateTime(now.year, now.month, now.day);
    return records.where((r) {
      final date = parseDate(r[spec.record.dateField]);
      if (date == null) return false;
      final day = DateTime(date.year, date.month, date.day);
      final done = isDone(r);
      return day.isBefore(today) && !done;
    }).length;
  }

  Map<String, num> groupTotals() {
    final map = <String, num>{};
    final groupField = spec.record.groupField;
    for (final record in records) {
      final key = '${record[groupField] ?? ''}'.trim();
      final label = key.isEmpty ? strings.t('none') : key;
      map[label] = (map[label] ?? 0) + amountOf(record);
    }
    final entries = map.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return {for (final e in entries) e.key: e.value};
  }

  /// Drop the example rows and leave the app empty. The user's own records are
  /// never touched: this only clears rows that came from the spec.
  Future<void> clearExamples() async {
    records = [];
    examplesActive = false;
    await _persistRecords();
    notifyListeners();
  }

  /// Replaces the whole set in one write, for an action that seats a class at
  /// once: thirty saves would be thirty writes and thirty rebuilds of the grid.
  Future<void> replaceAll(List<Map<String, dynamic>> next) async {
    records = next;
    examplesActive = false;
    await _persistRecords();
    notifyListeners();
  }

  Future<void> saveRecord(Map<String, dynamic> record) async {
    examplesActive = false;
    final id = record['id'];
    final index = records.indexWhere((r) => r['id'] == id);
    if (index >= 0) {
      records[index] = record;
    } else {
      records.add(record);
    }
    await _persistRecords();
    notifyListeners();
  }

  Future<void> deleteRecord(String id) async {
    records.removeWhere((r) => r['id'] == id);
    await _persistRecords();
    notifyListeners();
  }

  Future<void> _persistRecords() async {
    await _prefs.setString('records', jsonEncode(records));
  }

  // Second stores ----------------------------------------------------------

  /// The app's one list of people, when it declares one.
  ExtraStoreSpec? get rosterStore {
    for (final s in spec.extraStores) {
      if (s.roster) return s;
    }
    return null;
  }

  /// Everyone the roster holds, by name, in the order they were added.
  List<String> get rosterNames {
    final store = rosterStore;
    if (store == null) return const [];
    return [
      for (final r in extraRecordsOf(store.id))
        if (isOnRoster(r) && '${r[store.personField] ?? ''}'.trim().isNotEmpty)
          '${r[store.personField]}'.trim(),
    ];
  }

  /// The names already on the roster, as keys, in both languages.
  ///
  /// A seeded row carries one language of the name, but the register's rows
  /// carry the other: the examples' English names sit on the attendance rows
  /// while the roster shows Arabic in an Arabic app, and the two never matched.
  /// The key resolves both forms of a name the app knows through the spec's own
  /// pairs, so a name written in either language is recognised.
  Set<String> get rosterKeys => {
        for (final name in rosterNames) nameKey(name),
      };

  /// Add a name to the roster if it is not there yet. Returns true when a row
  /// was written, so a caller can tell "already known" from "added".
  Future<bool> ensureOnRoster(String name) async {
    final store = rosterStore;
    final trimmed = name.trim();
    if (store == null || trimmed.isEmpty) return false;
    if (rosterKeys.contains(nameKey(trimmed))) return false;
    final rows = [...extraRecordsOf(store.id)];
    final now = clock.now();
    rows.add({
      'id': '${now.microsecondsSinceEpoch}',
      'createdAt': now.toIso8601String(),
      'updatedAt': now.toIso8601String(),
      store.personField: trimmed,
    });
    await replaceExtra(store.id, rows);
    return true;
  }

  /// Where a child sits, in words the teacher can match to the grid.
  ///
  /// Two names that differ by one letter look identical on a card, and the
  /// teacher is being asked which child is which. The seat answers that: she is
  /// looking at the chart while she decides. Exact spelling first, because a
  /// folded pair (علي and على) folds to one key and the fold alone cannot tell
  /// the two rows apart.
  String seatNote(String name) {
    final store = rosterStore;
    if (store == null) return '';
    final exact = name.trim();
    Map<String, dynamic>? row;
    for (final r in extraRecordsOf(store.id)) {
      if ('${r[store.personField] ?? ''}'.trim() == exact) {
        row = r;
        break;
      }
    }
    if (row == null) {
      final key = nameKey(exact);
      for (final r in extraRecordsOf(store.id)) {
        if (nameKey('${r[store.personField] ?? ''}') == key) {
          row = r;
          break;
        }
      }
    }
    if (row == null) return '';
    final rowNo = _asInt(row['row']);
    final seatNo = _asInt(row['seat']);
    if (rowNo > 0 && seatNo > 0) {
      return arabic ? 'الصف $rowNo، المقعد $seatNo' : 'row $rowNo, seat $seatNo';
    }
    // No seat to point at, so the register is the next thing that tells one
    // child from the other: the days already taken under this spelling.
    final titleField = spec.record.titleField;
    final lines = records
        .where((r) => '${r[titleField] ?? ''}'.trim() == exact)
        .length;
    if (lines == 0) return arabic ? 'بلا مقعد بعد' : 'no seat yet';
    if (!arabic) return lines == 1 ? '1 line in the register' : '$lines lines in the register';
    if (lines == 1) return 'سطر واحد في السجل';
    if (lines == 2) return 'سطران في السجل';
    if (lines <= 10) return '$lines أسطر في السجل';
    return '$lines سطراً في السجل';
  }

  /// The row of the child with this name: exact spelling first, then the
  /// folded key, the same order the seat note uses.
  Map<String, dynamic>? _rosterRow(String name) {
    final store = rosterStore;
    if (store == null) return null;
    final exact = name.trim();
    for (final r in extraRecordsOf(store.id)) {
      if ('${r[store.personField] ?? ''}'.trim() == exact) return r;
    }
    final key = nameKey(exact);
    for (final r in extraRecordsOf(store.id)) {
      if (nameKey('${r[store.personField] ?? ''}') == key) return r;
    }
    return null;
  }

  /// The participation and behaviour counters, and when each last moved.
  ///
  /// They are keys on the roster row rather than fields in the spec, so the
  /// record editor - which draws the spec's fields - does not grow two boxes
  /// nobody asked for. Each carries its own date, which is the difference
  /// between a number a teacher can trust and one she has to guess at: a count
  /// with no when is a count from nowhere.
  int counter(String name, String key) => _asInt(_rosterRow(name)?[key]);

  DateTime? counterAt(String name, String key) {
    final raw = '${_rosterRow(name)?['${key}At'] ?? ''}';
    if (raw.isEmpty) return null;
    return DateTime.tryParse(raw);
  }

  Future<void> bumpCounter(String name, String key) async {
    final store = rosterStore;
    if (store == null) return;
    final rows = extraRecordsOf(store.id);
    final exact = name.trim();
    var at = rows.indexWhere((r) => '${r[store.personField] ?? ''}'.trim() == exact);
    if (at < 0) {
      final k = nameKey(exact);
      at = rows.indexWhere((r) => nameKey('${r[store.personField] ?? ''}') == k);
    }
    if (at < 0) return;
    final row = Map<String, dynamic>.from(rows[at]);
    row[key] = _asInt(row[key]) + 1;
    row['${key}At'] = clock.now().toIso8601String();
    final next = List<Map<String, dynamic>>.from(rows)..[at] = row;
    await replaceExtra(store.id, next);
  }

  /// Whether a roster row is a child on the list now.
  ///
  /// A child who leaves is not deleted: the register for the days they were in
  /// the room is a record of what happened, and a teacher may need it months
  /// later. The row keeps its name, its seat and its history, and gains the day
  /// it left; every list of children filters on this, so the next attendance
  /// sheet no longer carries them and the past still does.
  bool isOnRoster(Map<String, dynamic> row) =>
      '${row['leftOn'] ?? ''}'.trim().isEmpty;

  /// The children who have left, most recent first.
  List<String> get leftNames {
    final store = rosterStore;
    if (store == null) return const [];
    final rows = [
      for (final r in extraRecordsOf(store.id))
        if (!isOnRoster(r) && '${r[store.personField] ?? ''}'.trim().isNotEmpty)
          r,
    ]..sort((a, b) => '${b['leftOn']}'.compareTo('${a['leftOn']}'));
    return [for (final r in rows) '${r[store.personField]}'.trim()];
  }

  /// How many register lines name this child, in any spelling of the name.
  int registerLinesFor(String name) {
    final key = nameKey(name);
    final field = spec.record.titleField;
    return records.where((r) => nameKey('${r[field] ?? ''}') == key).length;
  }

  /// Takes a child off the list without touching what they did.
  Future<void> removeFromRoster(String name) async {
    final store = rosterStore;
    if (store == null) return;
    final key = nameKey(name);
    final rows = [...extraRecordsOf(store.id)];
    var changed = false;
    for (var i = 0; i < rows.length; i++) {
      if (nameKey('${rows[i][store.personField] ?? ''}') != key) continue;
      if (!isOnRoster(rows[i])) continue;
      rows[i] = {...rows[i], 'leftOn': clock.now().toIso8601String()};
      changed = true;
    }
    if (!changed) return;
    await replaceExtra(store.id, rows);
  }

  /// Puts a child back on the list. Their register lines were never touched, so
  /// there is nothing to re-enter.
  Future<void> restoreToRoster(String name) async {
    final store = rosterStore;
    if (store == null) return;
    final key = nameKey(name);
    final rows = [...extraRecordsOf(store.id)];
    var changed = false;
    for (var i = 0; i < rows.length; i++) {
      if (nameKey('${rows[i][store.personField] ?? ''}') != key) continue;
      if (isOnRoster(rows[i])) continue;
      final row = {...rows[i]}..remove('leftOn');
      rows[i] = row;
      changed = true;
    }
    if (!changed) return;
    await replaceExtra(store.id, rows);
  }

  /// The roster rows of a class that are on the list now, for the screens that
  /// show the class rather than the record.
  List<Map<String, dynamic>> currentRosterRows() {
    final store = rosterStore;
    if (store == null) return const [];
    return [
      for (final r in extraRecordsOf(store.id))
        if (isOnRoster(r) && '${r[store.personField] ?? ''}'.trim().isNotEmpty) r,
    ];
  }

  /// Names on the roster that may be one child, worst first.
  ///
  /// Nothing here changes a roster: a pair is offered, and the teacher says
  /// whether it is one child. A pair she has already answered is remembered and
  /// not offered again.
  List<DuplicatePair> get duplicateNames {
    final names = rosterNames;
    final answered = _prefs.getStringList('merge_answered') ?? const <String>[];
    final out = <DuplicatePair>[];
    for (var i = 0; i < names.length; i++) {
      for (var j = i + 1; j < names.length; j++) {
        final a = names[i];
        final b = names[j];
        // The fold is what a prefix is read against: it keeps the name in its
        // own letters, which the key does not (a known name's key is the
        // spelling the spec lists first, and the two halves of a seeded name
        // are not in the same script).
        final fa = foldName(a);
        final fb = foldName(b);
        final sure = nameKey(a) == nameKey(b);
        final likely = !sure &&
            ((!fa.contains(' ') && fb.startsWith('$fa ')) ||
                (!fb.contains(' ') && fa.startsWith('$fb ')));
        if (!sure && !likely) continue;
        if (answered.contains(DuplicatePair.keyFor(a, b))) continue;
        out.add(DuplicatePair(a, b, sure: sure));
      }
    }
    out.sort((x, y) => (x.sure ? 0 : 1).compareTo(y.sure ? 0 : 1));
    return out;
  }

  /// Records that these two names are not one child, so the app stops asking.
  Future<void> dismissDuplicate(DuplicatePair pair) async {
    final answered = [...(_prefs.getStringList('merge_answered') ?? const <String>[])];
    if (!answered.contains(pair.key)) answered.add(pair.key);
    await _prefs.setStringList('merge_answered', answered);
    notifyListeners();
  }

  /// One child, one name: everything written under [drop] moves to [keep].
  ///
  /// The teacher chooses which name survives. Attendance lines move. A day that
  /// already has a line under the kept name keeps that line and the other one
  /// goes, because two lines for one child on one day is the thing a register
  /// cannot show; the count of those days comes back so the sheet can say it
  /// before she agrees. The roster row that goes away hands its seat, pair,
  /// front-row need and notes to the row that stays when that row has none of
  /// its own, so a merge never unseats a child.
  ///
  /// With [dryRun] it counts and writes nothing, which is how the sheet shows
  /// what is about to happen.
  Future<Map<String, int>> mergeStudents({
    required String keep,
    required String drop,
    bool dryRun = false,
  }) async {
    final store = rosterStore;
    final kept = keep.trim();
    final gone = drop.trim();
    if (store == null || kept.isEmpty || gone.isEmpty || kept == gone) {
      return const {'lines': 0, 'days': 0};
    }
    // Two spellings that key to the same name (علي and على, or the two
    // languages of a seeded name) are told apart by the exact spelling; two that
    // do not are matched with the key as well, so a line written احمد moves to
    // أحمد.
    final keySame = nameKey(kept) == nameKey(gone);
    bool isKeep(Object? v) {
      final s = '${v ?? ''}'.trim();
      return s == kept || (!keySame && nameKey(s) == nameKey(kept));
    }

    bool isDrop(Object? v) {
      final s = '${v ?? ''}'.trim();
      return s == gone || (!keySame && nameKey(s) == nameKey(gone));
    }

    var lines = 0;
    var days = 0;

    // The register.
    final titleField = spec.record.titleField;
    final dateField = spec.record.dateField;
    final taken = <String>{
      for (final r in records)
        if (isKeep(r[titleField])) '${r[dateField] ?? ''}',
    };
    final next = <Map<String, dynamic>>[];
    var touched = false;
    for (final r in records) {
      if (!isDrop(r[titleField])) {
        next.add(r);
        continue;
      }
      touched = true;
      final date = '${r[dateField] ?? ''}';
      if (taken.contains(date)) {
        days++;
        continue;
      }
      next.add({...r, titleField: kept});
      taken.add(date);
      lines++;
    }
    if (touched && !dryRun) {
      records = next;
      await _persistRecords();
    }

    // Every other list that names a child: the marks, and any list like them.
    for (final other in spec.extraStores) {
      if (other.id == store.id) continue;
      if (other.record.titleField != store.personField) continue;
      final rows = extraRecordsOf(other.id);
      if (rows.isEmpty) continue;
      final seen = <String>{
        for (final r in rows)
          if (isKeep(r[other.record.titleField])) '${r[other.record.dateField] ?? ''}',
      };
      final out = <Map<String, dynamic>>[];
      var hit = false;
      for (final r in rows) {
        if (!isDrop(r[other.record.titleField])) {
          out.add(r);
          continue;
        }
        hit = true;
        final date = '${r[other.record.dateField] ?? ''}';
        if (seen.contains(date)) {
          days++;
          continue;
        }
        out.add({...r, other.record.titleField: kept});
        seen.add(date);
        lines++;
      }
      if (hit && !dryRun) await replaceExtra(other.id, out);
    }

    // The roster row itself.
    final rows = [...extraRecordsOf(store.id)];
    final keepIdx = rows.indexWhere((r) => isKeep(r[store.personField]));
    final dropIdx = rows.indexWhere((r) => isDrop(r[store.personField]));
    if (keepIdx >= 0 && dropIdx >= 0 && !dryRun) {
      final keepRow = {...rows[keepIdx]};
      final dropRow = rows[dropIdx];
      for (final e in dropRow.entries) {
        if (e.key == 'id' ||
            e.key == 'createdAt' ||
            e.key == 'updatedAt' ||
            e.key == store.personField) {
          continue;
        }
        final cur = keepRow[e.key];
        // A seat is row and seat above zero, so a zero on the row that stays
        // means the child has no seat: that is a gap to fill, not a value to
        // keep.
        final blank = cur == null ||
            (cur is String && cur.trim().isEmpty) ||
            cur == false ||
            (cur is num && cur == 0);
        if (blank) keepRow[e.key] = e.value;
      }
      rows[keepIdx] = keepRow;
      rows.removeAt(dropIdx);
      await replaceExtra(store.id, rows);
    }
    if (!dryRun) notifyListeners();
    return {'lines': lines, 'days': days};
  }

  /// Every name a record already carries joins the roster, once. The flag is
  /// what makes it once: a teacher who deletes a child from the roster must not
  /// find them back the next time the app opens.
  ///
  /// The comparison is the app's name key, not the raw string. The register's
  /// rows and the roster's may name the same child in the two languages, and a
  /// string comparison added the whole class a second time: eight children read
  /// fourteen on the Arabic screen. What the migration recognised, and the rows
  /// that turn out to be one name, are written down in a line the teacher can
  /// read ([rosterNote]) rather than settled in silence.
  Future<void> _migrateRegisterIntoRoster(SharedPreferences prefs) async {
    final store = rosterStore;
    if (store == null) return;
    if (prefs.getBool('roster_migrated') == true) return;
    final field = spec.record.titleField;
    final known = rosterKeys;
    // The spellings the list already holds, as written: a name that matches one
    // of these was on the list in its own language, which is no news. A name
    // that only matches through the key was written in the other language, and
    // that is the line the note reports.
    final exact = <String>{
      for (final name in rosterNames) foldName(name),
    };
    final rows = [...extraRecordsOf(store.id)];
    final now = clock.now();
    var added = 0;
    var bridged = 0;
    for (final r in records) {
      final name = '${r[field] ?? ''}'.trim();
      if (name.isEmpty) continue;
      final key = nameKey(name);
      if (known.contains(key)) {
        if (!exact.contains(foldName(name))) bridged++;
        continue;
      }
      known.add(key);
      rows.add({
        'id': '${now.microsecondsSinceEpoch + added}',
        'createdAt': now.toIso8601String(),
        'updatedAt': now.toIso8601String(),
        store.personField: name,
      });
      added++;
    }
    if (added > 0) {
      extraRecords[store.id] = rows;
      extraExamplesActive[store.id] = false;
      await prefs.setString('records_${store.id}', jsonEncode(rows));
    }
    // Two rows on the list that turn out to be one name are both kept and said
    // out loud: a duplicate the teacher can see is better than a merge she
    // cannot undo. The seating screen already asks about those pairs.
    final seen = <String, String>{};
    var pairs = 0;
    for (final row in rows) {
      if (!isOnRoster(row)) continue;
      final name = '${row[store.personField] ?? ''}'.trim();
      if (name.isEmpty) continue;
      final key = nameKey(name);
      if (seen.containsKey(key)) {
        pairs++;
      } else {
        seen[key] = name;
      }
    }
    // Only a register the teacher kept is worth a sentence. On a fresh install
    // the rows are the app's own examples, and in an Arabic app they are the
    // English half of the same seed names: nothing of hers was at risk, so a
    // line about a merge she did not experience would be noise on every first
    // open.
    if (!examplesActive && (bridged > 0 || pairs > 0)) {
      await prefs.setString(
        'roster_note',
        jsonEncode({
          'bridged': bridged,
          'added': added,
          'pairs': pairs,
          'classSize': rosterNames.length + added,
        }),
      );
    }
    await prefs.setBool('roster_migrated', true);
  }

  /// What the roster migration recognised, for the one line that says it.
  ///
  /// Null when there is nothing to say: a fresh install whose register and
  /// roster name the same children in the same language did not merge anything,
  /// and a screen that announced it would be noise. [dismissRosterNote] is the
  /// only way it goes away, so the line is read rather than missed.
  Map<String, dynamic>? get rosterNote {
    final raw = _prefs.getString('roster_note');
    if (raw == null || raw.isEmpty) return null;
    try {
      final data = jsonDecode(raw);
      if (data is Map) return data.cast<String, dynamic>();
    } catch (_) {
      // A note that cannot be read is not a reason to fail a screen.
    }
    return null;
  }

  Future<void> dismissRosterNote() async {
    await _prefs.remove('roster_note');
    notifyListeners();
  }

  ExtraStoreSpec? extraStore(String storeId) {
    for (final s in spec.extraStores) {
      if (s.id == storeId) return s;
    }
    return null;
  }

  List<Map<String, dynamic>> extraRecordsOf(String storeId) =>
      extraRecords[storeId] ?? const [];

  bool extraExamplesOn(String storeId) => extraExamplesActive[storeId] == true;

  /// One write for a whole store, for an action that seats or marks a class at
  /// once: a save per row would be a rebuild of the grid per row.
  Future<void> replaceExtra(String storeId, List<Map<String, dynamic>> next) async {
    extraRecords[storeId] = next;
    extraExamplesActive[storeId] = false;
    await _prefs.setString('records_$storeId', jsonEncode(next));
    notifyListeners();
  }

  Future<void> saveExtra(String storeId, Map<String, dynamic> record) async {
    extraExamplesActive[storeId] = false;
    final rows = extraRecords.putIfAbsent(storeId, () => []);
    final id = record['id'];
    final index = rows.indexWhere((r) => r['id'] == id);
    if (index >= 0) {
      rows[index] = record;
    } else {
      rows.add(record);
    }
    await _prefs.setString('records_$storeId', jsonEncode(rows));
    notifyListeners();
  }

  Future<void> deleteExtra(String storeId, String id) async {
    extraRecords[storeId]?.removeWhere((r) => r['id'] == id);
    await _prefs.setString('records_$storeId', jsonEncode(extraRecordsOf(storeId)));
    notifyListeners();
  }

  int rewardBonus = 0;
  int get effectiveFreeLimit => spec.freeLimit + rewardBonus;
  bool get atFreeLimit => records.length >= effectiveFreeLimit;

  /// A rewarded video adds room; it never removes the free tier.
  Future<void> addRewardBonus(int n) async {
    rewardBonus += n;
    await _prefs.setInt('reward_bonus', rewardBonus);
    notifyListeners();
  }

  // Checklist progress -----------------------------------------------------

  /// Checklist keys used to be the raw task id, which every entry in the
  /// library reuses ("t1"), so one tick meant the first step of every entry and
  /// the counter could never pass two. The key now carries its chapter and
  /// entry. A saved map from before that carries the old keys: each one is
  /// expanded to every step that shares its local id, which is exactly what the
  /// user saw ticked, and then the old key is dropped. The flag makes it once.
  Future<void> _migrateTaskKeys(SharedPreferences prefs) async {
    if (prefs.getBool('tasks_v2') == true) return;
    // Every key without a slash is an old one, ticked or not; the ticked ones
    // are the ones that have to be carried forward.
    final legacy = <String>{
      for (final key in taskState.keys)
        if (!key.contains('/')) key,
    };
    final ticked = <String>{
      for (final entry in taskState.entries)
        if (entry.value && !entry.key.contains('/')) entry.key,
    };
    if (legacy.isNotEmpty) {
      for (final chapter in content.chapters) {
        for (final item in chapter.items) {
          for (final task in item.tasks) {
            final local = task.id.split('/').last;
            if (ticked.contains(local)) taskState[task.id] = true;
          }
        }
      }
      for (final key in legacy) {
        taskState.remove(key);
      }
      await _prefs.setString('tasks', jsonEncode(taskState));
    }
    await prefs.setBool('tasks_v2', true);
  }

  bool taskDone(String id) => taskState[id] == true;

  Future<void> toggleTask(String id) async {
    taskState[id] = !(taskState[id] ?? false);
    await _prefs.setString('tasks', jsonEncode(taskState));
    notifyListeners();
  }

  int chapterDone(ChapterSpec chapter) => chapter.items.fold(
        0,
        (sum, item) =>
            sum + item.tasks.where((t) => taskDone(t.id)).length,
      );

  /// Steps done, counted over the library rather than over the stored map. The
  /// map can hold keys for steps that no longer exist (a chapter rewritten, or
  /// the old per-entry keys before the checklist carried its chapter), and a
  /// counter that adds those up can print more done than there are steps.
  int get totalDone {
    var done = 0;
    for (final chapter in content.chapters) {
      for (final item in chapter.items) {
        for (final task in item.tasks) {
          if (taskState[task.id] == true) done++;
        }
      }
    }
    return done;
  }

  Future<void> markChapter(ChapterSpec chapter, bool done) async {
    for (final item in chapter.items) {
      for (final task in item.tasks) {
        taskState[task.id] = done;
      }
    }
    await _prefs.setString('tasks', jsonEncode(taskState));
    notifyListeners();
  }

  // Backup -----------------------------------------------------------------

  String backupJson() => jsonEncode({
        'app': spec.id,
        'version': 1,
        'exportedAt': clock.now().toIso8601String(),
        'records': records,
        'tasks': taskState,
        'settings': {'language': language, 'currency': currency},
      });

  Future<bool> restoreJson(String raw) async {
    try {
      final data = jsonDecode(raw);
      if (data is! Map) return false;
      if ('${data['app']}' != spec.id) return false;
      final incoming = data['records'];
      if (incoming is List) {
        records = incoming
            .whereType<Map>()
            .map((e) => e.cast<String, dynamic>())
            .toList();
      }
      final tasks = data['tasks'];
      if (tasks is Map) {
        taskState = tasks.map((k, v) => MapEntry(k.toString(), v == true));
      }
      final settings = data['settings'];
      if (settings is Map) {
        if (settings['language'] is String) language = '${settings['language']}';
        if (settings['currency'] is String) currency = '${settings['currency']}';
        await _prefs.setString('language', language);
        await _prefs.setString('currency', currency);
      }
      await _persistRecords();
      await _prefs.setString('tasks', jsonEncode(taskState));
      notifyListeners();
      return true;
    } catch (_) {
      return false;
    }
  }
}
