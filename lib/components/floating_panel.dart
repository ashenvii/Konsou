import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'edged_plate.dart';

/// The drop shadow of what stands off the page: menus and popovers.
List<BoxShadow> get dropShadow => [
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

  /// A popover's width at [textScaler], [width] at the usual size: it grows
  /// with the text, as a menu sized to its content does, so a larger text size
  /// never cuts a label.
  static double widthFor(
    TextScaler textScaler, {
    double width = Tokens.popoverWidth,
  }) => textScaler.scale(width);

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: Tokens.wellCorners,
        boxShadow: dropShadow,
      ),
      child: EdgedPlate(fill: Tokens.panelFill, child: child),
    );
  }
}
