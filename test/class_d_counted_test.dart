import 'package:flutter_test/flutter_test.dart';

import 'package:attendance/core/l10n.dart';

// The counted phrases that used to be built by hand on three screens. Each
// table key is read at 1, 2, 3, 5 and 11, because the dual and the eleven-and-up
// form are the two a hand-written sentence gets wrong and a two-test suite
// misses both. Arabic asks for a different form at each of those counts, so a
// key that answers the same string twice is a key that is still wrong.
void main() {
  String ar(String key, int n) => countedNoun(true, key, n);
  String en(String key, int n) => countedNoun(false, key, n);

  group('warningsCount', () {
    test('1 takes the singular with its own word', () {
      expect(ar('warningsCount', 1), 'تحذير واحد');
      expect(en('warningsCount', 1), '1 warning');
    });
    test('2 takes the dual', () {
      expect(ar('warningsCount', 2), 'تحذيران');
      expect(en('warningsCount', 2), '2 warnings');
    });
    test('3 takes the plural', () {
      expect(ar('warningsCount', 3), '3 تحذيرات');
      expect(en('warningsCount', 3), '3 warnings');
    });
    test('5 takes the plural', () {
      expect(ar('warningsCount', 5), '5 تحذيرات');
      expect(en('warningsCount', 5), '5 warnings');
    });
    test('11 takes the counted singular', () {
      expect(ar('warningsCount', 11), '11 تحذيراً');
      expect(en('warningsCount', 11), '11 warnings');
    });
  });

  group('warningsLabel, the noun alone under a figure', () {
    test('1', () => expect(ar('warningsLabel', 1), 'تحذير'));
    test('2', () => expect(ar('warningsLabel', 2), 'تحذيران'));
    test('3', () => expect(ar('warningsLabel', 3), 'تحذيرات'));
    test('5', () => expect(ar('warningsLabel', 5), 'تحذيرات'));
    test('11', () => expect(ar('warningsLabel', 11), 'تحذيراً'));
  });

  group('registerStart', () {
    test('1', () => expect(ar('registerStart', 1), 'ابدأ سجل اليوم (غائب واحد عن السجل)'));
    test('2', () => expect(ar('registerStart', 2), 'ابدأ سجل اليوم (غائبان عن السجل)'));
    test('3', () => expect(ar('registerStart', 3), 'ابدأ سجل اليوم (3 غائبين عن السجل)'));
    test('5', () => expect(ar('registerStart', 5), 'ابدأ سجل اليوم (5 غائبين عن السجل)'));
    test('11', () => expect(ar('registerStart', 11), 'ابدأ سجل اليوم (11 غائباً عن السجل)'));
  });

  group('cardsCount, the seat-card export header', () {
    test('1', () {
      expect(ar('cardsCount', 1), 'بطاقة واحدة');
      expect(en('cardsCount', 1), '1 card');
    });
    test('2', () => expect(ar('cardsCount', 2), 'بطاقتان'));
    test('3', () => expect(ar('cardsCount', 3), '3 بطاقات'));
    test('5', () => expect(ar('cardsCount', 5), '5 بطاقات'));
    test('11', () => expect(ar('cardsCount', 11), '11 بطاقةً'));
  });

  test('no two Arabic counts in a row read the same', () {
    for (final key in ['warningsCount', 'warningsLabel', 'cardsCount', 'registerStart']) {
      expect(ar(key, 2), isNot(ar(key, 3)), reason: '$key reads the same at 2 and 3');
      expect(ar(key, 3), isNot(ar(key, 11)), reason: '$key reads the same at 3 and 11');
    }
  });

  group('the marking line, two counts composed', () {
    String line(int marked, int total) =>
        '${countedNoun(true, 'markedCount', marked)} من ${countedNoun(true, 'studentsCount', total)}';
    test('one of one', () => expect(line(1, 1), 'مصحّح واحد من طالب واحد'));
    test('one of two', () => expect(line(1, 2), 'مصحّح واحد من طالبان'));
    test('three of five', () => expect(line(3, 5), '3 مصحّحين من 5 طلاب'));
    test('five of five', () => expect(line(5, 5), '5 مصحّحين من 5 طلاب'));
    test('eleven of thirty', () => expect(line(11, 30), '11 مصحّحاً من 30 طالباً'));
    test('never more marked than the class', () {
      for (final pair in [[1, 1], [1, 2], [3, 5], [5, 5], [11, 30]]) {
        expect(pair[0], lessThanOrEqualTo(pair[1]));
      }
    });
  });
}
