import 'dart:math';

import 'net_timings.dart';

/// How long to wait after a failed request: 5 seconds, doubling with each
/// failure in a row, up to 10 minutes. A success starts it over.
class Backoff {
  Duration? _current;

  Duration next() {
    final previous = _current;
    final wait = previous == null
        ? NetTimings.backoffFirst
        : Duration(
            microseconds: min(
              previous.inMicroseconds * 2,
              NetTimings.backoffLongest.inMicroseconds,
            ),
          );
    _current = wait;
    return wait;
  }

  void reset() => _current = null;
}
