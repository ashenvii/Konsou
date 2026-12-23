import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// A rounded plate of one [fill] with a faint line round it, drawn over what
/// is on it, so a cover keeps the edge too. Cards and floating panels.
class EdgedPlate extends StatelessWidget {
  const EdgedPlate({super.key, required this.fill, required this.child});

  final Color fill;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: Tokens.wellCorners,
    child: DecoratedBox(
      position: DecorationPosition.foreground,
      decoration: BoxDecoration(
        borderRadius: Tokens.wellCorners,
        border: Border.all(color: Tokens.panelEdge),
      ),
      child: ColoredBox(color: fill, child: child),
    ),
  );
}
