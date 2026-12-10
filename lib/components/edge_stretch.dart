import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'wheel_curve.dart';

/// How far past its end a list stretches, in pixels, for the wheel push
/// [force] it was given, in pixels pushed, on a list [extent] tall: the first
/// pixels give a fifth as much, and no push takes it past a tenth of [extent].
double stretchFor(double force, double extent) =>
    _reachShare * extent * _tanh(2 * force / extent);

/// The push [stretchFor] turns into [stretch].
double forceFor(double stretch, double extent) {
  final share = (stretch / (_reachShare * extent)).clamp(0.0, 0.999);
  return _atanh(share) / 2 * extent;
}

const _reachShare = 0.1;

double _tanh(double x) {
  final e = math.exp(2 * x);
  return (e - 1) / (e + 1);
}

double _atanh(double x) => 0.5 * math.log((1 + x) / (1 - x));

/// A list's stretch past one of its ends over time, in pixels: pushed out by
/// the wheel, thrown out by a glide that runs into the end, then eased back.
/// Times are seconds from its start.
class EdgeStretch {
  EdgeStretch({required this.extent});

  /// The list's height, which sets how far it can stretch.
  final double extent;

  _Piece _piece = const _Rest();

  /// The stretch at [t].
  double valueAt(double t) => _piece.valueAt(t);

  /// How fast it stretches at [t], in pixels a second, out positive.
  double velocityAt(double t) {
    const step = 1 / 240;
    return (valueAt(t + step) - valueAt(t)) / step;
  }

  /// Whether it has eased all the way back by [t].
  bool isDoneAt(double t) => _piece is _Back && t >= _piece.end;

  /// A wheel notch of [pixels] pushing it further out at [t]: the push glides
  /// in the way a notch scrolls, and the list gives less the further out it
  /// is. A notch during a push adds to it and keeps its speed.
  void push(double t, double pixels) {
    final piece = _piece;
    if (piece is _Push && t < piece.end) {
      piece.force.retarget(t - piece.start, piece.force.target + pixels);
      return;
    }
    final force = forceFor(valueAt(t), extent);
    _piece = _Push(
      start: t,
      extent: extent,
      force: WheelCurve(from: force, to: force + pixels),
    );
  }

  /// A glide running into the end at [speed] pixels a second at [t], [past]
  /// pixels beyond it already: thrown past it by the square root of its
  /// speed, quickly, unless it was slow.
  void throwOut(double t, double speed, [double past = 0]) {
    final perMs = speed.abs() / 1000;
    final from = math.min(past, _reachShare * extent);
    _piece = _Held(from);
    if (speed.abs() < _slowestThrow) return _easeBack(t);
    final reach = math.min(
      _reachShare * extent,
      from + math.sqrt(perMs) * _throwPerRootSpeed,
    );
    final added = reach - from;
    final seconds = math.min(0.150, 0.0025 * added);
    _piece = _Out(
      start: t,
      end: t + seconds,
      from: from,
      to: reach,
      // slows into its peak over the second half: a curve that runs at speed
      // until the last moment stops like a wall (owner, 2026-12-10)
      curve: _scaled(0.25, 1.0, 0.5, 1.0, perMs),
    );
  }

  /// Called each frame: a push or throw that has landed starts easing back.
  void settle(double t) {
    final piece = _piece;
    if ((piece is _Push || piece is _Out) && t >= piece.end) {
      // the throw arrives at rest, so the way back leaves from rest too, and
      // eases into its speed: the peak rounds off instead of turning sharp
      _easeBack(piece.end);
    }
  }

  void _easeBack(double t) {
    final from = valueAt(t);
    final seconds = math.min(0.300, 0.015 * from);
    _piece = _Back(
      start: t,
      end: t + seconds,
      from: from,
      curve: const Cubic(0.4, 0, 0.25, 1),
    );
  }

  // a throw slower than this is no throw
  static const _slowestThrow = 200.0;
  static const _throwPerRootSpeed = 35.0;
}

// the curve's first handle, bent by the speed it starts at (pixels a
// millisecond), so a fast start leaves fast and a slow one gently
Cubic _scaled(double x1, double y1, double x2, double y2, double perMs) {
  final (a, b) = x1 * perMs < y1 ? (x1, x1 * perMs) : (y1 / perMs, y1);
  return Cubic(a, b, x2, y2);
}

sealed class _Piece {
  const _Piece();

  double get end;
  double valueAt(double t);
}

class _Held extends _Piece {
  const _Held(this.stretch);

  final double stretch;

  @override
  double get end => 0;

  @override
  double valueAt(double t) => stretch;
}

class _Rest extends _Piece {
  const _Rest();

  @override
  double get end => 0;

  @override
  double valueAt(double t) => 0;
}

class _Push extends _Piece {
  _Push({required this.start, required this.extent, required this.force});

  final double start;
  final double extent;
  final WheelCurve force;

  @override
  double get end => start + force.end;

  @override
  double valueAt(double t) => stretchFor(force.valueAt(t - start), extent);
}

class _Out extends _Piece {
  _Out({
    required this.start,
    required this.end,
    required this.from,
    required this.to,
    required this.curve,
  });

  final double start;
  @override
  final double end;
  final double from;
  final double to;
  final Cubic curve;

  @override
  double valueAt(double t) {
    if (t >= end) return to;
    final p = curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));
    return from + (to - from) * p;
  }
}

class _Back extends _Piece {
  _Back({
    required this.start,
    required this.end,
    required this.from,
    required this.curve,
  });

  final double start;
  @override
  final double end;
  final double from;
  final Cubic curve;

  @override
  double valueAt(double t) {
    if (t >= end || end <= start) return 0;
    final p = curve.transform(((t - start) / (end - start)).clamp(0.0, 1.0));
    return from * (1 - p);
  }
}
