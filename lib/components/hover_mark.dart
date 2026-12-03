import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'motion.dart';

/// The hover wash: a faint white over the child while [on], the same wash a
/// flat key shows (owner, 2026-12-03). It is drawn over the child, so a row
/// or a key with a fill of its own lightens too. It fades in and out, so a
/// pointer sweeping across a grid does not flicker.
class HoverMark extends StatelessWidget {
  const HoverMark({
    super.key,
    required this.on,
    required this.child,
    this.corners = BorderRadius.zero,
  });

  final bool on;
  final Widget child;

  /// Rounded for a key or a row inside a panel; square for a full width row.
  final BorderRadius corners;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: chooseMotionDuration(context, Tokens.motionOpen),
      curve: Curves.easeOut,
      // the off state is the same shape at no alpha, so the two blend
      foregroundDecoration: BoxDecoration(
        color: Tokens.ink.withValues(alpha: on ? Tokens.flatHoverAlpha : 0),
        borderRadius: corners,
      ),
      child: child,
    );
  }
}
