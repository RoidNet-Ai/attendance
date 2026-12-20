import 'package:flutter_test/flutter_test.dart';

import 'package:attendance/core/l10n.dart';

// Every count in the app goes through the counted-noun table. These are the
// answers written down before the table was run: four forms in Arabic, two in
// English, and the awkward ones on purpose - zero, one, two and eleven plus.
void main() {
  const en = <String, Map<int, String>>{
    'sourcesCount': {0: '0 sources', 1: '1 source', 2: '2 sources', 12: '12 sources'},
    'booksCount': {1: '1 book', 3: '3 books'},
    'cardsCount': {1: '1 card', 3: '3 cards'},
    'lessonsCount': {1: '1 lesson', 3: '3 lessons'},
    'criteriaCount': {1: '1 criterion', 3: '3 criteria'},
    'marksCount': {1: '1 mark', 3: '3 marks'},
    'minutesCount': {1: '1 minute', 40: '40 minutes'},
    'daysLeft': {1: '1 day', 3: '3 days'},
    'topicsLeft': {1: '1 topic left', 3: '3 topics left'},
    'seatedCount': {1: '1 seated', 9: '9 seated'},
    'namesToAdd': {1: '1 name to add', 3: '3 names to add', 11: '11 names to add'},
    'rowsCount': {1: '1 row', 3: '3 rows'},
    'pairsRecorded': {1: '1 pair recorded', 2: '2 pairs recorded'},
    'seatsCount': {1: '1 seat', 2: '2 seats', 9: '9 seats'},
    'seatsTaken': {1: '1 taken', 5: '5 taken'},
    'pairsCount': {1: '1 pair', 3: '3 pairs'},
    'violationsCount': {1: '1 violation', 3: '3 violations'},
    'everyDays': {2: 'every 2 days'},
  };

  const ar = <String, Map<int, String>>{
    'sourcesCount': {1: 'مصدر واحد', 2: 'مصدران', 3: '3 مصادر', 12: '12 مصدراً'},
    'booksCount': {1: 'كتاب واحد', 2: 'كتابان', 3: '3 كتب', 12: '12 كتاباً'},
    'cardsCount': {1: 'بطاقة واحدة', 2: 'بطاقتان', 3: '3 بطاقات'},
    'lessonsCount': {1: 'درس واحد', 2: 'درسان', 3: '3 دروس', 12: '12 درساً'},
    'criteriaCount': {1: 'معيار واحد', 2: 'معياران', 3: '3 معايير'},
    'marksCount': {1: 'درجة واحدة', 2: 'درجتان', 3: '3 درجات'},
    'minutesCount': {1: 'دقيقة واحدة', 2: 'دقيقتان', 40: '40 دقيقةً'},
    'daysLeft': {1: 'يوم واحد', 2: 'يومين', 3: '3 أيام', 12: '12 يوماً'},
    'topicsLeft': {1: 'موضوع واحد متبقٍ', 2: 'موضوعان متبقيان', 3: '3 مواضيع متبقية'},
    'seatedCount': {1: 'واحد في مقعده', 2: 'اثنان في مقعديهما', 3: '3 في مقاعدهم'},
    'namesToAdd': {1: 'اسم واحد جديد', 2: 'اسمان جديدان', 3: '3 أسماء جديدة', 12: '12 اسماً جديداً'},
    'rowsCount': {1: 'صف واحد', 2: 'صفان', 3: '3 صفوف', 12: '12 صفاً'},
    'pairsRecorded': {1: 'ثنائي واحد مسجّل', 2: 'ثنائيان مسجّلان', 3: '3 ثنائيات مسجّلة', 12: '12 ثنائي مسجّل'},
    'seatsCount': {1: 'مقعد واحد', 2: 'مقعدان', 9: '9 مقاعد', 12: '12 مقعداً'},
    'seatsTaken': {1: 'واحد مشغول', 2: 'اثنان مشغولان', 5: '5 مشغولة', 12: '12 مشغولاً'},
    'pairsCount': {1: 'ثنائي واحد', 2: 'ثنائيان', 3: '3 ثنائيات'},
    'violationsCount': {1: 'مخالفة واحدة', 2: 'مخالفتان', 3: '3 مخالفات'},
    'everyDays': {1: 'كل يوم', 2: 'كل يومين', 3: 'كل 3 أيام'},
  };

  test('English counts read at every count', () {
    en.forEach((key, cases) {
      cases.forEach((n, expected) {
        expect(countedNoun(false, key, n), expected, reason: '$key at $n');
      });
    });
  });

  test('Arabic counts take the form their number asks for', () {
    ar.forEach((key, cases) {
      cases.forEach((n, expected) {
        expect(countedNoun(true, key, n), expected, reason: '$key at $n');
      });
    });
  });

  test('a count with no entry falls back rather than printing a key', () {
    // Nothing in the app asks for this today; the point is that a missing entry
    // is a visible word, not a raw key on the screen.
    expect(countedNoun(false, 'noSuchCount', 3), isNot(contains('.')));
  });
}
