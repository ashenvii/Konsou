import 'dart:async';

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'spring_to.dart';

/// A row that replaces a skeleton: it fades in and rises [Tokens.arriveRise]
/// into place on the app spring, [order] steps of [Tokens.arriveStagger]
/// after the first, so a list arrives top row first. [rise], [stagger] and
/// [wait], before the first, slow it for lines read one by one. Without
/// [arrive], or with animations off, it simply shows.
class ArriveIn extends StatefulWidget {
  const ArriveIn({
    super.key,
    required this.arrive,
    required this.order,
    required this.child,
    this.rise = Tokens.arriveRise,
    this.stagger = Tokens.arriveStagger,
    this.wait = Duration.zero,
  });

  /// Read once, when the row first builds: a row already on screen never
  /// arrives again.
  final bool arrive;
  final int order;
  final Widget child;
  final double rise;
  final Duration stagger;
  final Duration wait;

  @override
  State<ArriveIn> createState() => _ArriveInState();
}

class _ArriveInState extends State<ArriveIn>
    with SingleTickerProviderStateMixin {
  late final _controller = AnimationController.unbounded(vsync: this, value: 1);
  Timer? _wait;
  var _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (!widget.arrive || MediaQuery.disableAnimationsOf(context)) return;
    _controller.value = 0;
    _wait = Timer(
      widget.wait + widget.stagger * widget.order,
      () => _controller.springTo(1, buildSpring()),
    );
  }

  @override
  void dispose() {
    _wait?.cancel();
    _controller.dispose();
    super.dispose();
  }

  // the spring may run past 1; the fade stops there
  late final _fade = _controller.drive(const _Clamped());

  @override
  Widget build(BuildContext context) => FadeTransition(
    opacity: _fade,
    // a screen reader hears it at once, not after its turn
    alwaysIncludeSemantics: true,
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, child) => Transform.translate(
        offset: Offset(0, widget.rise * (1 - _controller.value)),
        child: child,
      ),
      child: widget.child,
    ),
  );
}

class _Clamped extends Animatable<double> {
  const _Clamped();

  @override
  double transform(double t) => t.clamp(0.0, 1.0);
}
