import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'motion.dart';
import 'spring_to.dart';

/// A flat tool: nothing drawn at rest, a soft wash under the pointer, a
/// deeper one while pressed, and the whole key shrinking a little so the press
/// answers at once. It is for the everyday tools; the raised key
/// ([RaisedKey]) is kept for the main action. [tint] and the alphas set
/// another wash, as Close turns red.
class FlatKey extends StatelessWidget {
  const FlatKey({
    super.key,
    required this.child,
    this.sunk = false,
    this.lit = false,
    this.tint = Tokens.ink,
    this.litAlpha = Tokens.flatHoverAlpha,
    this.sunkAlpha = Tokens.flatPressAlpha,
    this.corners = Tokens.keyCorners,
    this.shrink = true,
  });

  final Widget child;
  final bool sunk;
  final bool lit;
  final Color tint;
  final double litAlpha;
  final double sunkAlpha;
  final BorderRadius corners;

  /// Shrinks while pressed. Off for a menu row, which only deepens.
  final bool shrink;

  @override
  Widget build(BuildContext context) {
    final alpha = sunk ? sunkAlpha : (lit ? litAlpha : 0.0);
    // the wash comes in quickly and leaves slowly
    final duration = chooseMotionDuration(
      context,
      alpha > 0 ? Tokens.motionHoverIn : Tokens.motionHoverOut,
    );
    // the shrink is a spring, so a press let go halfway turns straight back
    return SpringTo(
      value: sunk && shrink ? Tokens.pressScale : 1,
      response: Tokens.springPressResponse,
      builder: (context, scale, child) =>
          Transform.scale(scale: scale, child: child),
      child: AnimatedContainer(
        duration: duration,
        curve: Curves.easeOut,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: alpha),
          borderRadius: corners,
        ),
        child: child,
      ),
    );
  }
}
