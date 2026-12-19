# Testing notes

## The suite can hang on asset loading, and it is the runner, not the app

Seen on 20 December 2026, on a fresh clone of this repo with no local changes:

- `flutter test` (the whole directory) hangs while loading an asset. The run
  prints `loading test/...` and never gets to a test, then dies with
  `Bad state: Cannot close sink while adding stream`.
- Running the same files one at a time (`flutter test test/app_test.dart`) passes
  in about a second each, every time.
- The same hang appeared in the `citation` repo the same night, and there too it
  disappeared when the files were run individually.

What it is not: it is not a deadlock in app code, and it is not a golden that
grew too big. A pristine clone hangs the same way, and the hang follows the
number of files run together rather than any particular test.

What to do: run the files individually, or in small groups, and treat a
whole-directory hang as this known flake rather than as a regression. If it
starts failing in CI, pin the asset order and run with `--concurrency=1` to see
whether it still reproduces before looking at the app.
