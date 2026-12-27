import 'dart:async';

import 'package:flutter/gestures.dart' show kPressTimeout, kPrimaryButton;
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'motion.dart';
import 'pressable.dart';
import 'row_glide.dart';
import 'touch_target.dart';

/// A row's or card's answer to a finger: the hover's wash over [child], and
/// nothing changes size. It waits [kPressTimeout], so a scroll that starts on
/// it does not flash, or comes at once on a tap quicker than that. A key
/// inside that takes the press leaves it dark. In a [RowGlideScope] it covers
/// what the scope's highlight would. On the PC, where the pointer lights it,
/// it does nothing.
class PressWash extends StatefulWidget {
  const PressWash({super.key, required this.child});

  final Widget child;

  @override
  State<PressWash> createState() => _PressWashState();
}

class _PressWashState extends State<PressWash>
    with SingleTickerProviderStateMixin {
  late final _wash = AnimationController(vsync: this);
  Timer? _wait;
  // where the finger went down, until it lifts or moves off
  Offset? _down;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _wash
      ..duration = chooseMotionDuration(context, Tokens.motionHoverIn)
      ..reverseDuration = chooseMotionDuration(context, Tokens.motionOpen);
  }

  @override
  void dispose() {
    _wait?.cancel();
    _wash.dispose();
    super.dispose();
  }

  void _press(PointerDownEvent event) {
    if (_down != null ||
        event.buttons != kPrimaryButton ||
        Pressable.hasTaken(event.pointer)) {
      return;
    }
    _down = event.position;
    _wait = Timer(kPressTimeout, _wash.forward);
  }

  // a finger can lift off a row that has left the list
  void _move(PointerMoveEvent event) {
    if (!mounted) return;
    final down = _down;
    if (down != null && hasMovedOff(context, event, down)) _leave();
  }

  void _lift(PointerUpEvent _) {
    if (!mounted || _down == null) return;
    if (_wait!.isActive) _wash.value = 1;
    _leave();
  }

  void _leave() {
    if (!mounted) return;
    _wait?.cancel();
    _down = null;
    _wash.reverse();
  }

  @override
  Widget build(BuildContext context) {
    if (!TouchTarget.active) return widget.child;
    final scope = RowGlideScope.maybeOf(context);
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _press,
      onPointerMove: _move,
      onPointerUp: _lift,
      onPointerCancel: (_) => _leave(),
      child: CustomPaint(
        foregroundPainter: _WashPainter(
          _wash,
          inset: scope?.inset ?? 0,
          corners: scope?.corners ?? Tokens.wellCorners,
        ),
        child: widget.child,
      ),
    );
  }
}

class _WashPainter extends CustomPainter {
  _WashPainter(this.wash, {required this.inset, required this.corners})
    : super(repaint: wash);

  final Animation<double> wash;
  final double inset;
  final BorderRadius corners;

  final _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    if (wash.value == 0) return;
    _paint.color = Tokens.ink.withValues(
      alpha: Tokens.flatHoverAlpha * wash.value,
    );
    canvas.drawRRect(
      corners.toRRect(Rect.fromLTRB(inset, 0, size.width - inset, size.height)),
      _paint,
    );
  }

  @override
  bool? hitTest(Offset position) => false;

  @override
  bool shouldRepaint(_WashPainter old) =>
      wash != old.wash || inset != old.inset || corners != old.corners;
}
