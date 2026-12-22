# Teacher Kit: store screenshots

App: Teacher Kit: Plan, Seat, Mark (com.android `com.roidnet.attendance`, repo `RoidNet-Ai/attendance`).
Every card in every frame is a real capture rendered by the app's own widget tests in
`test/goldens` at commit `c1debb2`. Nothing here is a redrawn screen.

Paths are relative to the app repo root.

```
store/screenshots/
  app-store/en/01-09.png     1290x2796   App Store 6.7in
  app-store/ar/01-09.png     1290x2796
  app-store/en/search.png    1290x2796   first image, composed to read at search size
  app-store/ar/search.png    1290x2796
  google-play/en/01-08.png   1080x1920   9:16
  google-play/ar/01-08.png   1080x1920
  google-play/en/feature.png 1024x500    Play feature graphic
  google-play/ar/feature.png 1024x500
```

## Frames

| # | Screen captured | English caption | Arabic caption |
|---|-----------------|-----------------|----------------|
| 01 | register (home) | The register takes minutes, the attendance rate is already worked out | السجل دقائق، ونسبة الحضور محسوبة سلفاً |
| 02 | plan, the week | The week adds up before you commit to it | الأسبوع يُجمع قبل أن تلتزم به |
| 03 | seats, grid and warning | The pair that must not sit together is flagged first | الثنائي الممنوع يُنبَّه إليه قبل الطباعة |
| 04 | mark, weighted total | A mark that shows the sum behind it | درجة تُظهر الحساب الذي جاءت منه |
| 05 | rate tool with a result (42 of 48, 87.50) | The rate, worked out while you mark | النسبة تُحسب وأنت تسجّل |
| 06 | the eight calculators | Eight calculators, and no spreadsheet | ثماني حاسبات، بلا جداول |
| 07 | add-a-line editor | Present, late, absent, excused, in one pass | حاضر، متأخر، غائب، بعذر، في تمريرة واحدة |
| 08 | export the register | What the office asks for, exported in a tap | ما يطلبه المكتب يُصدَّر بضغطة |
| 09 | settings | Your records leave as a file you own | سجلاتك تخرج ملفاً تملكه |

Play carries frames 01-08 at 1080x1920.

## Rules the set follows

- One language per image. No frame mixes Arabic and English.
- Each caption states the app's promise and does not repeat a phrase printed on the card below it.
- The numbers on every card are the app's own example data, not invented.
- The phone card bleeds off the bottom of the frame; nothing is cut at the top of a card.

## Palette

paper `#FAF6EF`, primary `#8A3B2E`, accent `#2F6B63`, ink `#20201C`.
