/// Every wait and delay of the app that is not an animation. Plain Dart. The
/// network, MAL and sync ones are in lib/net/net_timings.dart.
abstract final class Timings {
  // how long the Library waits after a background save before it reloads, and
  // the shorter wait after data a screen asked for, such as a score on screen
  static const Duration reloadGap = Duration(seconds: 10);
  static const Duration screenReloadGap = Duration(milliseconds: 1500);

  // the shown entry map tries a first read that failed again after the first
  // wait, twice as long each time it fails again, up to the longest: the
  // waits Riverpod itself gives a provider that fails
  static const Duration entriesReadRetry = Duration(milliseconds: 200);
  static const Duration entriesReadRetryMost = Duration(milliseconds: 6400);

  // how long episode presses on a title rest before they are saved as one
  // edit; each press shows at once, and the count on screen never waits for it
  static const Duration episodeSettle = Duration(milliseconds: 500);

  // a page that has more under its foot shows it once it stands still
  static const Duration scrollPeekWait = Duration(milliseconds: 900);

  // holding minus or plus: the wait before it repeats, the gap between steps
  // at first, then quicker, then five at a time, and when each pace begins
  static const Duration holdDelay = Duration(milliseconds: 500);
  // a finger's, as long as Android itself waits
  static const Duration touchHoldDelay = Duration(milliseconds: 400);
  static const Duration holdGap = Duration(milliseconds: 150);
  static const Duration holdGapQuick = Duration(milliseconds: 80);
  static const Duration holdGapJump = Duration(milliseconds: 120);
  static const Duration holdQuickAfter = Duration(milliseconds: 1500);
  static const Duration holdJumpAfter = Duration(milliseconds: 3000);

  // a short pause after the last key, so the online search runs once per word
  // and not once per letter
  static const Duration searchDebounce = Duration(milliseconds: 350);

  // how long Quick search holds the list's rows for MAL's after the debounce,
  // so they arrive together; past it the list shows alone, since a slow or
  // backing-off MAL must not keep an offline-first list waiting. MAL answers
  // a 10-row search in about 0.7 s (measured 2026-12-10)
  static const Duration searchListWait = Duration(milliseconds: 1000);

  // Quick search reads the list again this long after it opens, once its
  // panel has grown, so the read never lands inside the opening spring
  static const Duration quickOpenSettle = Duration(milliseconds: 400);

  // Quick search reads the list this long after the app starts, once the
  // first screens are up, so its first open already has Recent ready
  static const Duration quickWarmDelay = Duration(seconds: 2);

  // how often Settings and the sync cloud say again how long ago the last
  // sync was
  static const Duration agoRefresh = Duration(seconds: 30);

  // how long a list's highlight waits on a row the pointer has left before it
  // fades, so crossing the gap between two rows does not turn it off
  static const Duration rowGlideHold = Duration(milliseconds: 80);

  // how long a Library row Undo changed stays lit before it fades, the scroll
  // to it included
  static const Duration rowLitHold = Duration(milliseconds: 1200);

  // the window: the pause after the last resize before its size is logged,
  // before its place is saved, and before a restored place is trusted
  static const Duration windowLogSettle = Duration(milliseconds: 400);
  static const Duration windowSaveDelay = Duration(milliseconds: 300);
  static const Duration windowRestoreSettle = Duration(milliseconds: 1500);

  // how long a note being typed rests before it is kept as a draft
  static const Duration draftSettle = Duration(milliseconds: 400);

  // a browser takes a moment to come up, and a second press of its key before
  // that would open the page twice
  static const Duration openAgainGap = Duration(seconds: 1);

  // how long nobody touches the Support page before one long scene plays
  static const Duration nekomimiAlone = Duration(seconds: 60);

  // how long the one in the logo keeps still on his own: this and up to as
  // much again. And how long his name stays after a tap on a phone
  static const Duration nekomimiStill = Duration(seconds: 40);
  static const Duration nekomimiName = Duration(milliseconds: 1600);

  // how often what falls through the bar's picture takes its next small step
  static const Duration seasonAirStep = Duration(milliseconds: 50);
}
