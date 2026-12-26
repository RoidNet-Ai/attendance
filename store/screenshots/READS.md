# Frame reads

One line per committed frame: path, who read it, the date, a one-word verdict, and the reason
where the verdict is not clean. A frame with no line here is UNREAD, not passed.

Verdicts: **clean** (both bands whole: the card's first row of text is whole and its
last row is whole with the surface closing), **continuing** (both bands whole, the
surface running past the bottom edge - a legitimate end, rule 15), **sliced** (a row,
glyph or control with its bottom taken off - a defect), **unread**.

Coverage: the two bands named in the `read` column, cut from the committed png and shown as a
crop scaled to 860px wide (0.65x for a phone frame, 0.42x for iPad) - enough to see a glyph or a
control with its edge taken off, not a 1:1 pixel read. The
band between them was not read frame by frame; it is app content between the composer's
headline and the card's last row, and the gate measures its size. A frame is clean *of
the bands read*, which is what the column is for, so a later reader can audit the claim
rather than trust it.
is whole and the surface runs past the edge - a legitimate end, rule 15), **sliced** (a row,
glyph or control with its bottom taken off - a defect), **unread**.

| frame | reader | date | read | verdict | note |
|---|---|---|---|---|---|
| app-store/ar/01.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'المكتبة / 45 عنصراً' header whole, card closes |
| app-store/ar/02.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes below an empty panel |
| app-store/ar/03.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'البعد عن السبورة: لا أحد بعد الصف الرابع' whole, card closes |
| app-store/ar/04.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | tiles 4 3 2 1 whole with 60, card closes |
| app-store/ar/05.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| app-store/ar/06.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | panel top edge visible, body below the cut |
| app-store/ar/07.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| app-store/ar/08.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'دروس الوحدة مقسومة على الدروس الأسبوعية.' whole, card closes |
| app-store/ar/09.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'استعادة نسخة' row whole, card closes |
| app-store/en/01.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'Criteria 350 / 400 of the mark' and 'Lessons 6' whole, card closes |
| app-store/en/02.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| app-store/en/03.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | 'Distance from the board: 0 of 8 sit beyond row 4' whole, card continues |
| app-store/en/04.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | tiles 1 2 3 4 whole with 60, card closes |
| app-store/en/05.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| app-store/en/06.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'Periods needed' row whole with chevron, card closes |
| app-store/en/07.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| app-store/en/08.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'Lessons in the unit divided by lessons a week.' whole, card closes |
| app-store/en/09.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | panel tops at the edge, last row above them whole |
| google-play/ar/01.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | '8 في مقاعدهم · تحذير واحد' whole, panel closes |
| google-play/ar/02.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| google-play/ar/03.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | 'الصفوف' panel opens, body below the cut |
| google-play/ar/04.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | '30%' and '90' whole; the tile row below is cut |
| google-play/ar/05.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| google-play/ar/06.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | panel tops at the edge |
| google-play/ar/07.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| google-play/ar/08.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | panel tops at the edge |
| google-play/en/01.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | 'Present' chip and the segmented bar whole, card closes |
| google-play/en/02.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| google-play/en/03.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | 'By row' panel opens, body below the cut |
| google-play/en/04.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | 'Use of evidence / 30%' panel opens |
| google-play/en/05.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| google-play/en/06.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | '...how much a student has missed.' whole, card closes |
| google-play/en/07.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | clean | card closes |
| google-play/en/08.png | Instinct Agent | 2026-12-26 | card top 200px + card bottom 170px | continuing | panel tops at the edge |

34 frames: 24 clean, 10 continuing, 0 sliced, 0 unread.
