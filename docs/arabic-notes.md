# Arabic notes

The strings live in two files that carry the same copy, `assets/spec.json` and
`assets/content.json`. A change has to be made in both or the app drifts against
itself; every change below was made in both.

## Changed

Wrong word (2), wrong phrasing (1):

- "Take the register" was `خذ السجل`, "take the record" - the English idiom
  carried across word for word. A teacher does not take the record, they take
  the register. Now `سجّل الحضور`.
- "Seat the class" was `اجلس الصف` - the intransitive verb, so the Arabic told
  the teacher to sit down rather than seat the children. Now `أجلس`.
- "an observable" was `كسلوك ملاحظ`, "an observed behaviour". It is a behaviour
  someone else can observe: now `كسلوك قابل للملاحظة`.

## Checked and left alone

- `اكتب نسبة مدرستك` for "Write down the school's threshold" is vague - which
  ratio? - but it is not wrong, and the clearer version is a longer label in a
  list of short ones. A layout decision, not a meaning one.
- The status words are right: حاضر / غائب / متأخر / بعذر.

## How much was looked at

158 pairs were extracted into the review set, out of 859 Arabic strings in this
repo - about 18%. The pair set was checked by rule and the strings that failed
were read against their English; those are the ones above. The rest of the pair
set, and everything outside it, was not read by a reader.

## Why this app gets read first next time

A teacher reads these while standing in front of thirty children. A wrong
instruction here is not a bad sentence, it is a room doing the wrong thing.
