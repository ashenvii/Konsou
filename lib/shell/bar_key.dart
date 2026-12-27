import 'package:flutter/widgets.dart';

import '../components/flat_key.dart';
import '../components/focus_ring.dart';
import '../components/touch_target.dart';
import '../design/tokens.dart';

/// One key in the title bar: a flat key a control tall, centred in a slot
/// as tall as the bar. The window buttons and Support are all this.
class BarKey extends StatelessWidget {
  const BarKey({
    super.key,
    required this.child,
    required this.lit,
    required this.sunk,
    this.focused = false,
    this.tint = Tokens.ink,
    this.litAlpha = Tokens.flatHoverAlpha,
    this.sunkAlpha = Tokens.flatPressAlpha,
  });

  final Widget child;
  final bool lit;
  final bool sunk;
  final bool focused;
  final Color tint;
  final double litAlpha;
  final double sunkAlpha;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: Tokens.windowButtonWidth,
      height: Tokens.barHeight,
      child: Center(
        child: SizedBox(
          width: TouchTarget.active
              ? TouchTarget.keyHeight
              : Tokens.windowKeyWidth,
          height: TouchTarget.active
              ? TouchTarget.keyHeight
              : Tokens.windowKeyHeight,
          child: FocusRing(
            on: focused,
            corners: Tokens.keyCorners,
            child: FlatKey(
              lit: lit,
              sunk: sunk,
              tint: tint,
              litAlpha: litAlpha,
              sunkAlpha: sunkAlpha,
              child: Center(child: child),
            ),
          ),
        ),
      ),
    );
  }
}
