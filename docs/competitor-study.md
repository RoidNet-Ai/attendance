# Competitor study — attendance (Teacher Kit)

Date: 2026-12-30. Method note: keyword/store-review tooling was checked
through API/CI routes only (no browser). Items that could not be verified
live are marked **unverified** and are used only as design guidance, never
as quoted facts. No review text, rating or price below is presented as a
live-verified quote.

## Competitors considered

Teacher attendance / class-management apps teachers commonly compare:
ClassDojo, TeacherKit, iDoceo, Class123, Additio, and generic
"attendance register" apps. **Unverified** live prices/ratings for each
were not asserted; the pricing decision uses the fleet pattern instead
(weekly/monthly/yearly/lifetime with a real discount pair, regional
prices by the stores' standard conversion from the USD base).

## Repeated complaint themes (design guidance, unverified quotes)

1. Marking is slow: many taps per student, menus inside menus.
   - Ours: one tap per student on Present/Absent/Late/Excused, plus
     "Mark all present", classes as chips, search.
2. Basic export locked behind a subscription; data feels rented.
   - Ours: shareable CSV report in the free tier, backup/restore kept,
     lifetime option beside subscriptions, generous free register
     (300 records, rewarded video adds 50 more).
3. No warning until absence is already a problem.
   - Ours: absence warnings at 3+ absences or a rate under 80%,
     rate ring for the day, month grid with present/total per day.
4. Cluttered screens, small text, hard to use standing in front of a class.
   - Ours: one question per page in onboarding and add-student flow,
     large bold type, colourful hero, simple Arabic (clear Fusha) and
     simple English, Latin digits.
5. Arabic/RTL treated as an afterthought.
   - Ours: Arabic written as original copy, RTL layout, language names
     never break across lines.
6. Attendance alone, plan/seating/marks in other apps.
   - Ours: attendance first, with week plan, seating (keep-apart and
     front-row warnings) and weighted marking in the same app, one
     roster shared across tools.
7. Data loss / account required.
   - Ours: offline, no account, data on the phone, backup/restore.

## Pricing decision

Products: `pro_weekly`, `pro_monthly`, `pro_yearly`, `pro_lifetime`,
discount pair `pro_yearly_discount`, `pro_lifetime_discount`.
Free stays generous: full marking, classes, month view, warnings and
report sharing; Pro removes ads and lifts the register limit.
Store/RevenueCat matching is verified live before any submission;
nothing is claimed matched until read back from all three.

## Live store/products evidence (2026-12-30, read-only CI)

- `products_bulk_audit` run 52832258063: Play no record, Apple no
  record, RevenueCat project exists with `pro_lifetime` only.
- `play_audit` 52832268292, `apple_fleet_audit` 52832278182,
  `omar2_prices` 52832286988, `play_products_state` 52832296437
  confirm: no Play listing/products, no Apple record/IAPs.
- keywords.roidnet.com has no API/CI route in workspace or org
  (code search 0); competitor prices/reviews above stay unverified.
- Before submission: create Play + Apple records and the six products
  in both stores, link RevenueCat, then read back matched IDs/prices
  (regional prices by standard conversion from USD base).
