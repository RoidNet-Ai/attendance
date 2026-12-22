/// The app's one read of the wall clock.
///
/// Every date the app shows or compares goes through here, so a capture can pin
/// the day it renders. A golden that carries today's date fails on the first run
/// after midnight, and a suite that goes red every night teaches everyone that
/// red means re-baseline rather than look at it.
///
/// The pin is off unless something calls [debugPinNow], which only the capture
/// tests do. A shipped build reads the real clock: a frozen date in a release
/// would be a worse bug than the one this exists to prevent.
library;

DateTime Function() _now = DateTime.now;

/// The current date and time, or the pinned one inside a capture test.
DateTime now() => _now();

/// A stamp unique within this process, for ids.
///
/// Never pinned: two records written inside one pinned test must not collide,
/// and an id is not a date.
String uniqueStamp() => DateTime.now().microsecondsSinceEpoch.toString();

/// Pin the clock to [fixed] for a capture, or unpin it with null.
void debugPinNow(DateTime? fixed) {
  _now = fixed == null ? DateTime.now : () => fixed;
}
