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
    this.picked = false,
  });

  /// A row of a list: the pop wash Quick search's highlight has, inset from
  /// the row's edges with well corners (owner, 2026-12-07), not the faint
  /// white over the full width.
  final bool picked;

  final bool on;
  final Widget child;

  /// Rounded for a key or a row inside a panel; square for a full width row.
  final BorderRadius corners;

  @override
  Widget build(BuildContext context) {
    if (picked) {
      return Stack(
        children: [
          Positioned.fill(
            left: Tokens.space2,
            right: Tokens.space2,
            child: IgnorePointer(
              child: AnimatedContainer(
                duration: chooseMotionDuration(context, Tokens.motionOpen),
                curve: Curves.easeOut,
                decoration: BoxDecoration(
                  color: Tokens.popWash.withValues(
                    alpha: on ? Tokens.popWash.a : 0,
                  ),
                  borderRadius: Tokens.wellCorners,
                ),
              ),
            ),
          ),
          child,
        ],
      );
    }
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
