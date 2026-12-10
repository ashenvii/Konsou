import 'dart:async';

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'spring_to.dart';

/// A row that replaces a skeleton: it fades in and rises [Tokens.arriveRise]
/// into place on the app spring, [order] steps of [Tokens.arriveStagger]
/// after the first, so a list arrives top row first. Without [arrive], or
/// with animations off, it simply shows.
class ArriveIn extends StatefulWidget {
  const ArriveIn({
    super.key,
    required this.arrive,
    required this.order,
    required this.child,
  });

  /// Read once, when the row first builds: a row already on screen never
  /// arrives again.
  final bool arrive;
  final int order;
  final Widget child;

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
      Tokens.arriveStagger * widget.order,
      () => _controller.springTo(1, appSpring()),
    );
  }

  @override
  void dispose() {
    _wait?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, child) {
      final t = _controller.value;
      return Opacity(
        opacity: t.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, Tokens.arriveRise * (1 - t)),
          child: child,
        ),
      );
    },
    child: widget.child,
  );
}
