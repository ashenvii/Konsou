import 'dart:math' as math;

// Chromium's smooth wheel scroll, ported from
// cc/animation/scroll_offset_animation_curve.cc (ease-in-out curve, inverse
// delta duration) and ui/gfx/geometry/cubic_bezier.cc (solve and slope).
// Times are in seconds.

// durations are counted in 60 Hz frames, then divided down to seconds
const _durationDivisor = 60.0;
const _inverseDeltaRampStartPx = 120.0;
const _inverseDeltaRampEndPx = 480.0;
const _inverseDeltaMinDuration = 6.0;
const _inverseDeltaMaxDuration = 12.0;
const _inverseDeltaSlope =
    (_inverseDeltaMinDuration - _inverseDeltaMaxDuration) /
    (_inverseDeltaRampEndPx - _inverseDeltaRampStartPx);
const _inverseDeltaOffset =
    _inverseDeltaMaxDuration - _inverseDeltaRampStartPx * _inverseDeltaSlope;

const _epsilon = 0.01;

// how far ahead a retarget may plan at the present speed, with room for the
// ease out
const _velocityBoundFactor = 2.5;
const _slopeLimit = 1000.0;

// ease-in-out's control points
const _x1 = 0.42;
const _y1 = 0.0;
const _x2 = 0.58;
const _y2 = 1.0;

/// How long one wheel segment of [delta] pixels runs: 0.2 s up to 120 px,
/// down to 0.1 s at 480 px and more, so a bigger jump is not slower.
double wheelSegmentSeconds(double delta) =>
    (_inverseDeltaOffset + delta.abs() * _inverseDeltaSlope).clamp(
      _inverseDeltaMinDuration,
      _inverseDeltaMaxDuration,
    ) /
    _durationDivisor;

/// One wheel glide: from where it started to its target on an ease-in-out
/// curve. A new notch mid-glide moves the target ([retarget]) and keeps the
/// speed it had, so a run of notches is one smooth movement.
class WheelCurve {
  WheelCurve({required double from, required double to})
    : _initial = from,
      _target = to,
      _timing = const _Bezier(_x1, _y1, _x2, _y2),
      _end = wheelSegmentSeconds(to - from);

  double _initial;
  double _target;
  _Bezier _timing;
  // when the segment in use began, and when the glide lands
  double _retargeted = 0;
  double _end;

  double get target => _target;

  /// When it lands, in seconds from its start.
  double get end => _end;

  /// Where it is [t] seconds after it started.
  double valueAt(double t) {
    final duration = _end - _retargeted;
    t -= _retargeted;
    if (duration <= 0 || t >= duration) return _target;
    if (t <= 0) return _initial;
    final progress = _timing.solve(t / duration);
    return _initial + (_target - _initial) * progress;
  }

  /// Its speed [t] seconds after it started, in pixels a second.
  double velocityAt(double t) {
    final duration = _end - _retargeted;
    if (duration <= 0) return 0;
    final slope = _timing.slope((t - _retargeted) / duration);
    return slope * ((_target - _initial) / duration);
  }

  /// Aims at [to] from where it is at [t], keeping its speed.
  void retarget(double t, double to) {
    t = math.max(t, _retargeted);
    // the same target: a new segment would only be longer
    if ((_target - to).abs() < _epsilon) {
      _target = to;
      return;
    }
    final current = valueAt(t);
    final delta = to - current;
    if (delta.abs() < _epsilon) {
      _retargeted = t;
      _end = t;
      _target = to;
      return;
    }
    if (_end - _retargeted <= 0) {
      _end = wheelSegmentSeconds(delta);
      _target = to;
      return;
    }
    final velocity = velocityAt(t);
    final duration = math.min(
      wheelSegmentSeconds(delta),
      _boundBySpeed(velocity, delta),
    );
    if (duration < _epsilon) {
      _target = to;
      _end = t;
      return;
    }
    final slope = (velocity * (duration / delta)).clamp(
      -_slopeLimit,
      _slopeLimit,
    );
    _timing = _Bezier(_x1, _x1 * slope, _x2, _y2);
    _initial = current;
    _target = to;
    _end = t + duration;
    _retargeted = t;
  }

  /// Moves the whole glide by [by], as when the list above it changes size.
  void shift(double by) {
    _initial += by;
    _target += by;
  }

  // how long the new distance takes at the present speed, so a fast run
  // that needs only a little more does not rubber-band
  static double _boundBySpeed(double velocity, double delta) {
    if (delta.abs() < _epsilon) return 0;
    if (velocity.abs() < _epsilon) return double.infinity;
    final bound = delta / velocity * _velocityBoundFactor;
    return bound < 0 ? double.infinity : bound;
  }
}

/// A cubic bezier from (0, 0) to (1, 1) through two control points, solved
/// for y at a given x, as Chromium's gfx::CubicBezier does.
class _Bezier {
  const _Bezier(double x1, double y1, double x2, double y2)
    : _cx = 3 * x1,
      _bx = 3 * (x2 - x1) - 3 * x1,
      _ax = 1 - 3 * x1 - (3 * (x2 - x1) - 3 * x1),
      _cy = 3 * y1,
      _by = 3 * (y2 - y1) - 3 * y1,
      _ay = 1 - 3 * y1 - (3 * (y2 - y1) - 3 * y1);

  final double _ax, _bx, _cx, _ay, _by, _cy;

  static const _bezierEpsilon = 1e-7;
  static const _newtonIterations = 4;

  double _sampleX(double t) => ((_ax * t + _bx) * t + _cx) * t;
  double _sampleY(double t) => ((_ay * t + _by) * t + _cy) * t;
  double _derivativeX(double t) => (3 * _ax * t + 2 * _bx) * t + _cx;
  double _derivativeY(double t) => (3 * _ay * t + 2 * _by) * t + _cy;

  double _solveT(double x) {
    var t = x;
    for (var i = 0; i < _newtonIterations; i++) {
      final error = _sampleX(t) - x;
      if (error.abs() < _bezierEpsilon) return t;
      final d = _derivativeX(t);
      if (d.abs() < _bezierEpsilon) break;
      t -= error / d;
    }
    // bisection, which always gets there
    var low = 0.0;
    var high = 1.0;
    t = x;
    while (low < high) {
      final at = _sampleX(t);
      if ((at - x).abs() < _bezierEpsilon) return t;
      if (x > at) {
        low = t;
      } else {
        high = t;
      }
      t = (low + high) / 2;
      if (high - low < _bezierEpsilon) break;
    }
    return t;
  }

  double solve(double x) => _sampleY(_solveT(x.clamp(0.0, 1.0)));

  double slope(double x) {
    final t = _solveT(x.clamp(0.0, 1.0));
    final dx = _derivativeX(t);
    final dy = _derivativeY(t);
    if (dx == 0 && dy == 0) return 0;
    if (dx == 0) return dy > 0 ? double.maxFinite : -double.maxFinite;
    return dy / dx;
  }
}
