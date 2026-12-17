import 'dart:math' as math;

/// How long one wheel segment of [delta] pixels runs: 0.2 s up to 120 px,
/// shorter as the jump grows, down to 0.1 s from 480 px, so a bigger jump is
/// not slower.
double getWheelSegmentSeconds(double delta) {
  const short = (pixels: 120.0, seconds: 0.2);
  const long = (pixels: 480.0, seconds: 0.1);
  final along = ((delta.abs() - short.pixels) / (long.pixels - short.pixels))
      .clamp(0.0, 1.0);
  return short.seconds + (long.seconds - short.seconds) * along;
}

/// One wheel glide from where it started to its target, easing in and out.
/// A new notch mid-glide moves the target ([retarget]) and keeps the place
/// and the speed it had, so a run of notches is one smooth movement.
///
/// Each segment is a cubic in time that leaves its start at the speed it was
/// given and comes to rest on its target. From rest it is the plain ease in
/// and out, 3p² - 2p³ of the way at p of the time.
class WheelCurve {
  WheelCurve({required double from, required double to})
    : _from = from,
      _target = to,
      _end = getWheelSegmentSeconds(to - from);

  // the segment in use: where and how fast it began, in pixels and pixels a
  // second, and when it began and lands, in seconds from the glide's start
  double _from;
  double _target;
  double _speed = 0;
  double _start = 0;
  double _end;

  // a retarget closer than this to the target is the same target
  static const _samePlace = 0.01;

  double get target => _target;

  /// When it lands, in seconds from its start.
  double get end => _end;

  double get _duration => _end - _start;

  /// Where it is [t] seconds after it started.
  double valueAt(double t) {
    if (t >= _end) return _target;
    if (t <= _start) return _from;
    final progress = (t - _start) / _duration;
    final eased = progress * progress * (3 - 2 * progress);
    // what the starting speed adds, gone again by the end
    final carried = progress * (1 - progress) * (1 - progress);
    return _from + (_target - _from) * eased + _speed * _duration * carried;
  }

  /// Its speed [t] seconds after it started, in pixels a second.
  double velocityAt(double t) {
    if (t >= _end) return 0;
    final progress = (math.max(t, _start) - _start) / _duration;
    final eased = 6 * progress * (1 - progress);
    final carried = (1 - progress) * (1 - 3 * progress);
    return (_target - _from) * eased / _duration + _speed * carried;
  }

  /// Aims at [to] from where it is at [t], keeping its speed.
  void retarget(double t, double to) {
    // the same target: a new segment would only be longer
    if ((_target - to).abs() < _samePlace) {
      _target = to;
      return;
    }
    t = math.max(t, _start);
    final place = valueAt(t);
    final speed = velocityAt(t);
    final delta = to - place;
    var duration = getWheelSegmentSeconds(delta);
    // a segment that starts at speed toward its target runs past it and back
    // unless it lands within 3 times the time the distance takes at that
    // speed, so a fast run that needs only a little more lands sooner
    if (speed * delta > 0) duration = math.min(duration, 3 * delta / speed);
    _from = place;
    _target = to;
    _speed = speed;
    _start = t;
    _end = t + duration;
  }

  /// Moves the whole glide by [by], as when the list above it changes size.
  void shift(double by) {
    _from += by;
    _target += by;
  }
}
