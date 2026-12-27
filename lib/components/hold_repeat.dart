import 'dart:async';

import 'package:flutter/foundation.dart' show ValueChanged;

import '../design/timings.dart';
import 'touch_target.dart';

/// How many a held key steps at once.
const _holdJump = 5;

/// The pace of a held key, [held] after it went down: the gap before the
/// next step and how many it takes. It is slow at first, quicker after
/// [Timings.holdQuickAfter], and takes five at a time after
/// [Timings.holdJumpAfter] (owner, 2026-12-05).
({Duration gap, int by}) holdPace(Duration held) {
  if (held >= Timings.holdJumpAfter) {
    return (gap: Timings.holdGapJump, by: _holdJump);
  }
  if (held >= Timings.holdQuickAfter) {
    return (gap: Timings.holdGapQuick, by: 1);
  }
  return (gap: Timings.holdGap, by: 1);
}

/// Steps while a key is held: once as it goes down, then, after
/// [Timings.holdDelay] or a finger's [Timings.touchHoldDelay], again and again
/// at the pace of [holdPace]. A finger's first step waits for the hold or for
/// [lift], since it may be the start of a scroll.
class HoldRepeat {
  Timer? _timer;
  var _held = Duration.zero;
  ValueChanged<int>? _onLift;

  bool get running => _timer != null;

  /// Steps once at once, or with [waits] at the hold or the lift; [step] is
  /// told how many each time.
  void start(ValueChanged<int> step, {bool waits = false}) {
    stop();
    if (waits) {
      _onLift = step;
    } else {
      step(1);
    }
    _held = TouchTarget.active ? Timings.touchHoldDelay : Timings.holdDelay;
    _timer = Timer(_held, () => _tick(step));
  }

  void _tick(ValueChanged<int> step) {
    _onLift = null;
    final pace = holdPace(_held);
    step(pace.by);
    _held += pace.gap;
    _timer = Timer(pace.gap, () => _tick(step));
  }

  /// The key is let go: a step still waiting is taken now.
  void lift() {
    final step = _onLift;
    stop();
    step?.call(1);
  }

  /// Ends it with no further step.
  void stop() {
    _onLift = null;
    _timer?.cancel();
    _timer = null;
  }
}
