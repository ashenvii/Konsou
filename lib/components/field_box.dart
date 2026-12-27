import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'focus_ring.dart';
import 'motion.dart';

/// The box every text field sits in, and the title bar's search: a fill a
/// step lighter than the page, lighter again under the pointer ([hovered]),
/// ringed in garnet while it has the keyboard ([focused]) (owner, 2026-12-03,
/// field B).
///
/// A box with no [height] grows with its [child] from [minHeight].
class FieldBox extends StatelessWidget {
  const FieldBox({
    super.key,
    required this.child,
    this.width,
    this.height,
    this.minHeight = 0,
    this.padding = const EdgeInsets.symmetric(horizontal: Tokens.space2),
    this.hovered = false,
    this.focused = false,
    this._fill,
  });

  final double? width;
  final double? height;
  final double minHeight;
  final EdgeInsetsGeometry padding;
  final bool hovered;
  final bool focused;
  final Widget child;

  /// The box's own fill: the ground where it sits on a panel of the same
  /// shade, as in a sheet.
  Color get fill => _fill ?? Tokens.fieldFill;
  final Color? _fill;

  @override
  Widget build(BuildContext context) {
    return FocusRing(
      on: focused,
      color: Tokens.pop.withValues(alpha: Tokens.fieldFocusAlpha),
      corners: Tokens.wellCorners,
      child: AnimatedContainer(
        duration: chooseMotionDuration(context, Tokens.motionOpen),
        curve: Curves.easeOut,
        width: width,
        height: height,
        constraints: BoxConstraints(minHeight: minHeight),
        padding: padding,
        decoration: BoxDecoration(
          color: hovered && !focused ? Tokens.fieldHover : fill,
          borderRadius: Tokens.wellCorners,
        ),
        foregroundDecoration: BoxDecoration(
          borderRadius: Tokens.wellCorners,
          border: focused ? null : Border.all(color: Tokens.fieldEdge),
        ),
        child: child,
      ),
    );
  }
}
