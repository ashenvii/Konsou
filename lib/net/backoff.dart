import 'dart:math';

import 'net_timings.dart';

/// How long to wait after a failed request: 5 seconds, doubling with each
/// failure in a row, up to [longest]. A success starts it over.
class Backoff {
  Backoff({this.longest = NetTimings.backoffLongest});

  final Duration longest;
  Duration? _current;

  Duration next() {
    final previous = _current;
    final wait = previous == null
        ? NetTimings.backoffFirst
        : Duration(
            microseconds: min(
              previous.inMicroseconds * 2,
              longest.inMicroseconds,
            ),
          );
    _current = wait;
    return wait;
  }

  void reset() => _current = null;
}
