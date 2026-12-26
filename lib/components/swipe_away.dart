import 'package:flutter/widgets.dart';

import 'spring_to.dart';

/// Something a finger can throw off the screen, down or to a side: it follows
/// the finger, and let go far or quickly enough it goes on that way and
/// [onAway] is told. Otherwise it springs back.
class SwipeAway extends StatefulWidget {
  const SwipeAway({
    super.key,
    required this.onAway,
    required this.onHeld,
    required this.child,
  });

  final VoidCallback onAway;

  /// Told when a finger takes hold of it and when it lets go.
  final ValueChanged<bool> onHeld;
  final Widget child;

  @override
  State<SwipeAway> createState() => _SwipeAwayState();
}

class _SwipeAwayState extends State<SwipeAway>
    with SingleTickerProviderStateMixin {
  // how far along [_way] it is, in pixels
  late final _far = AnimationController.unbounded(vsync: this);
  // the way this drag goes, settled as it starts
  Offset _way = Offset.zero;
  var _gone = false;

  static const _enough = 45.0;
  static const _flick = 400.0;

  @override
  void dispose() {
    _far.dispose();
    super.dispose();
  }

  void _move(DragUpdateDetails drag) {
    if (_gone) return;
    final delta = drag.delta;
    if (_way == Offset.zero) {
      if (delta == Offset.zero) return;
      _way = delta.dx.abs() > delta.dy.abs()
          ? const Offset(1, 0)
          : const Offset(0, 1);
    }
    final along = delta.dx * _way.dx + delta.dy * _way.dy;
    // up is no way out, so it hardly follows
    final next = _far.value + along;
    _far.value = _way.dy > 0 && next < 0 ? _far.value + along * 0.2 : next;
  }

  void _drop(DragEndDetails drag) {
    if (_gone) return;
    widget.onHeld(false);
    final velocity = drag.velocity.pixelsPerSecond;
    final speed = velocity.dx * _way.dx + velocity.dy * _way.dy;
    final far = _far.value;
    final side = _way.dx > 0;
    final flicked = speed.abs() > _flick && (side || speed > 0);
    final away = flicked || (side ? far.abs() : far) > _enough;
    if (!away) {
      if (_way != Offset.zero) _settle(0, speed);
      return;
    }
    _gone = true;
    final size = context.size!;
    final out =
        (flicked ? speed : far).sign * (side ? size.width : size.height);
    _settle(out * 1.5, speed);
    // it fades on its way
    widget.onAway();
  }

  void _settle(double to, double speed) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _far.value = to;
    } else {
      _far.springTo(to, buildSpring(), speed: speed);
    }
  }

  void _start(DragStartDetails _) {
    if (_gone) return;
    _far.stop();
    // caught on its way back, it keeps to the way it was going
    if (_far.value.abs() < 1) _way = Offset.zero;
    widget.onHeld(true);
  }

  @override
  Widget build(BuildContext context) => Semantics(
    onDismiss: widget.onAway,
    child: GestureDetector(
      excludeFromSemantics: true,
      onPanStart: _start,
      onPanUpdate: _move,
      onPanEnd: _drop,
      child: AnimatedBuilder(
        animation: _far,
        builder: (context, child) =>
            Transform.translate(offset: _way * _far.value, child: child),
        child: widget.child,
      ),
    ),
  );
}
