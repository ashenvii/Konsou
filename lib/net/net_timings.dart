/// Every wait, gap and timeout of the network, MAL and sync code. Plain Dart,
/// and in lib/net so the folders that may not import lib/design can use it;
/// listed in notes/design/tokens.md with the tokens.
abstract final class NetTimings {
  // wait between MAL requests, and how long the API gate waits on one. MAL
  // answers in well under a second when it answers; about 1 in 80 never did in
  // the owner's log, and each of those held the queue for the old 30 s
  static const Duration requestGap = Duration(milliseconds: 500);
  static const Duration malRequestTimeout = Duration(seconds: 15);

  // wait between picture downloads
  static const Duration coverRequestGap = Duration(milliseconds: 100);

  // any other request, so a stalled connection never holds its queue until
  // Windows drops the socket
  static const Duration requestTimeout = Duration(seconds: 30);

  // the synced file going up or down: a big list is over 3 MB, which a slow
  // line does not move in 30 s
  static const Duration driveFileTimeout = Duration(minutes: 2);

  // after a failed request: the first wait, doubling with each failure in a
  // row up to the longest
  static const Duration backoffFirst = Duration(seconds: 5);
  static const Duration backoffLongest = Duration(minutes: 10);

  // wait after a change before it is synced, and the longest Close waits for a
  // last sync
  static const Duration syncChangeDelay = Duration(seconds: 3);
  static const Duration syncCloseLimit = Duration(seconds: 3);

  // how often an open Konsou asks Drive whether another device changed the
  // list. Each ask is 5 of the 1,000,000 units a minute all users share, so
  // this is good for about 30,000 people at once
  static const Duration syncLookGap = Duration(seconds: 10);

  // how often a Konsou left open looks for a newer version
  static const Duration updateCheckGap = Duration(hours: 24);

  // the longest going back to a copy waits for a sync first
  static const Duration syncRestoreLimit = Duration(seconds: 10);
}
