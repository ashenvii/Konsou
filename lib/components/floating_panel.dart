import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// The drop shadow of what stands off the page: menus, popovers, the
/// Library's filter bar.
const dropShadow = [
  BoxShadow(
    color: Tokens.shadow,
    blurRadius: Tokens.shadowBlur,
    offset: Offset(0, Tokens.shadowDrop),
  ),
];

/// The look of menus and popovers: a panel lifted above the page, a step
/// lighter than the bar, with a faint edge (owner, 2026-12-03, menu B).
class FloatingPanel extends StatelessWidget {
  const FloatingPanel({super.key, required this.child});

  final Widget child;

  /// A popover's width at [textScaler]: it grows with the text, as a menu
  /// sized to its content does, so a larger text size never cuts a label.
  static double widthFor(TextScaler textScaler) =>
      textScaler.scale(Tokens.popoverWidth);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: Tokens.wellCorners,
        boxShadow: dropShadow,
      ),
      // the edge is drawn over the fill, inside the corners
      child: ClipRRect(
        borderRadius: Tokens.wellCorners,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            borderRadius: Tokens.wellCorners,
            border: Border.all(color: Tokens.panelEdge),
          ),
          child: ColoredBox(color: Tokens.panelFill, child: child),
        ),
      ),
    );
  }
}
