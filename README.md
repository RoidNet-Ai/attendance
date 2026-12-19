# Teacher Kit: Plan, Seat, Mark

The week plan, the seating and the marking, in one place

Plan a unit as lessons with an objective each, seat a class on a grid that warns before you print, and mark against criteria with weights. One home shows the day, and each of the three tools works on its own records. No account, no server, no analytics.

- Package: `com.roidnet.attendance`
- Repo: `attendance`
- Ads and purchases are wired but inert until their ids exist: an empty id
  means no ad is requested and billing stays unconfigured.

## Build

```
flutter pub get
flutter analyze
flutter test
```

`flutter test` on the whole directory can hang in this sandbox while loading an
asset; the files pass one at a time. See `docs/testing-notes.md` before
spending a night on it.
