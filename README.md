# Attendance Tracker: Teacher

Daily attendance per class, with the rate and the record

Records one line per student per day, counts the rate per student and per class, and exports the register the way a school office asks for it. Built for the teacher who keeps attendance on paper today: no student accounts, no server, no analytics.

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
