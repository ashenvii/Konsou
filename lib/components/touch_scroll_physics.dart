import 'dart:math' as math;

import 'package:flutter/gestures.dart' show kMinFlingVelocity;
import 'package:flutter/widgets.dart';

/// How a list moves under a finger: inside its ends as every list on an
/// Android phone does, where a small flick goes a short way and a hard one
/// far. Over a [BouncingScrollPhysics] it keeps the bounce at the ends, which
/// a pull down to sync and a sheet's list need.
class TouchScrollPhysics extends ScrollPhysics {
  const TouchScrollPhysics({super.parent});

  @override
  TouchScrollPhysics applyTo(ScrollPhysics? ancestor) =>
      TouchScrollPhysics(parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    if (velocity.abs() < tolerance.velocity) return null;
    return _Fling(
      from: position.pixels,
      velocity: velocity,
      end: velocity > 0 ? position.maxScrollExtent : position.minScrollExtent,
      spring: spring,
      tolerance: tolerance,
    );
  }

  @override
  double get minFlingVelocity => kMinFlingVelocity;

  // a finger put down on a moving list has stopped it: nothing is carried on
  @override
  double carriedMomentum(double existingVelocity) => 0;

  @override
  double? get dragStartDistanceMotionThreshold => null;
}

/// Flutter's Android fling, which hands its speed to the bounce at the [end] it
/// is going to.
class _Fling extends Simulation {
  _Fling({
    required double from,
    required double velocity,
    required double end,
    required SpringDescription spring,
    super.tolerance,
  }) : _glide = ClampingScrollSimulation(
         position: from,
         velocity: velocity,
         tolerance: tolerance,
       ) {
    final distance = _glide.x(double.infinity) - from;
    final share = (end - from) / distance;
    if (share >= 1) return;
    // the glide covers 1 - (1 - t) ^ rate of its way, turned round for t
    _crosses =
        distance * _rate / velocity * (1 - math.pow(1 - share, 1 / _rate));
    _bounce = ScrollSpringSimulation(
      spring,
      end,
      end,
      // as much as Flutter's own bounce takes over, or it goes far past the end
      _glide
          .dx(_crosses)
          .clamp(
            -BouncingScrollSimulation.maxSpringTransferVelocity,
            BouncingScrollSimulation.maxSpringTransferVelocity,
          ),
      tolerance: tolerance,
    );
  }

  // ClampingScrollSimulation's own deceleration rate, which it keeps to itself
  static final _rate = math.log(0.78) / math.log(0.9);

  final ClampingScrollSimulation _glide;
  // null when it stops before the end, else when it gets there
  ScrollSpringSimulation? _bounce;
  var _crosses = double.infinity;

  @override
  double x(double time) =>
      time <= _crosses ? _glide.x(time) : _bounce!.x(time - _crosses);

  @override
  double dx(double time) =>
      time <= _crosses ? _glide.dx(time) : _bounce!.dx(time - _crosses);

  @override
  bool isDone(double time) => time <= _crosses
      ? _bounce == null && _glide.isDone(time)
      : _bounce!.isDone(time - _crosses);
}
