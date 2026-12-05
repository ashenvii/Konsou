import 'dart:async';

import 'package:flutter/foundation.dart' show ValueChanged;

import '../design/timings.dart';

/// How many a held key steps at once.
const holdJump = 5;

/// The pace of a held key, [held] after it went down: the gap before the
/// next step and how many it takes. It is slow at first, quicker after
/// [Timings.holdQuickAfter], and takes [holdJump] at a time after
/// [Timings.holdJumpAfter] (owner, 2026-12-05).
({Duration gap, int by}) holdPace(Duration held) {
  if (held >= Timings.holdJumpAfter) {
    return (gap: Timings.holdGapJump, by: holdJump);
  }
  if (held >= Timings.holdQuickAfter) {
    return (gap: Timings.holdGapQuick, by: 1);
  }
  return (gap: Timings.holdGap, by: 1);
}

/// Steps while a key is held: once as it goes down, then, after
/// [Timings.holdDelay], again and again at the pace of [holdPace].
class HoldRepeat {
  Timer? _timer;
  var _held = Duration.zero;

  bool get running => _timer != null;

  /// Steps once at once; [step] is told how many each time.
  void start(ValueChanged<int> step) {
    stop();
    step(1);
    _held = Timings.holdDelay;
    _timer = Timer(Timings.holdDelay, () => _tick(step));
  }

  void _tick(ValueChanged<int> step) {
    final pace = holdPace(_held);
    step(pace.by);
    _held += pace.gap;
    _timer = Timer(pace.gap, () => _tick(step));
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }
}
