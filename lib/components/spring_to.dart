import 'dart:math' show pi;

import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// A spring by Apple's two numbers: [response], about how many seconds it
/// takes to get there, and [damping], 1 for no overshoot and less to bounce.
SpringDescription buildSpring({
  double response = Tokens.springResponse,
  double damping = Tokens.springDamping,
}) => SpringDescription(
  mass: 1,
  stiffness: (2 * pi / response) * (2 * pi / response),
  damping: 4 * pi * damping / response,
);

/// Springs a controller to [target] from where it is and how fast it is
/// going, then lands on [target] exactly, as the spring stops within a hair
/// of it. A new call takes over, and a disposed controller never lands.
/// [speed] stands in for the controller's own, for one a finger let go.
extension SpringFrom on AnimationController {
  TickerFuture springTo(
    double target,
    SpringDescription spring, {
    double? speed,
    Tolerance tolerance = Tolerance.defaultTolerance,
  }) {
    final run = animateWith(
      SpringSimulation(
        spring,
        value,
        target,
        speed ?? velocity,
        tolerance: tolerance,
      ),
    );
    run.then((_) => value = target);
    return run;
  }
}

/// Moves a number to [value] on a spring. A new value takes over from where
/// the number is and how fast it is going, so a press let go halfway, or a
/// hover that ends mid lift, turns back without a jump. Under reduced motion
/// the number jumps.
class SpringTo extends StatefulWidget {
  const SpringTo({
    super.key,
    required this.value,
    required this.builder,
    this.child,
    this.response = Tokens.springResponse,
    this.damping = Tokens.springDamping,
  });

  final double value;
  final ValueWidgetBuilder<double> builder;
  final Widget? child;
  final double response;
  final double damping;

  @override
  State<SpringTo> createState() => _SpringToState();
}

class _SpringToState extends State<SpringTo>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController.unbounded(
    vsync: this,
    value: widget.value,
  );

  @override
  void didUpdateWidget(SpringTo old) {
    super.didUpdateWidget(old);
    if (widget.value == old.value) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = widget.value;
      return;
    }
    _controller.springTo(
      widget.value,
      buildSpring(response: widget.response, damping: widget.damping),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) =>
        widget.builder(context, _controller.value, child),
    child: widget.child,
  );
}
