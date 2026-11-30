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

/// The raised panel look of menus and popovers.
class FloatingPanel extends StatelessWidget {
  const FloatingPanel({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        borderRadius: Tokens.keyCorners,
        boxShadow: dropShadow,
      ),
      // the fill and the lit top edge are inside the corners, so a row's
      // hover mark stops at them
      child: ClipRRect(
        borderRadius: Tokens.keyCorners,
        child: DecoratedBox(
          position: DecorationPosition.foreground,
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: Tokens.edgeLight)),
          ),
          child: ColoredBox(color: Tokens.raised, child: child),
        ),
      ),
    );
  }
}
