/// Every wait and delay of the app that is not an animation. Plain Dart. The
/// network, MAL and sync ones are in lib/net/net_timings.dart.
abstract final class Timings {
  // how long the Library waits after a background save before it reloads, and
  // the shorter wait after data a screen asked for, such as a score on screen
  static const Duration reloadGap = Duration(seconds: 10);
  static const Duration screenReloadGap = Duration(milliseconds: 1500);

  // a short pause after the last key, so the online search runs once per word
  // and not once per letter
  static const Duration searchDebounce = Duration(milliseconds: 350);

  // the notes field saves this long after the last key
  static const Duration notesSaveAfter = Duration(seconds: 1);

  // the window: the pause after the last resize before its size is logged,
  // before its place is saved, and before a restored place is trusted
  static const Duration windowLogSettle = Duration(milliseconds: 400);
  static const Duration windowSaveDelay = Duration(milliseconds: 300);
  static const Duration windowRestoreSettle = Duration(milliseconds: 1500);
}
