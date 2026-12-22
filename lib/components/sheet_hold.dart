import 'package:flutter/widgets.dart';

/// Keeps a click on a sheet from being a click on the dim under it, and makes
/// the sheet one route for a screen reader, named by its title.
class SheetHold extends StatelessWidget {
  const SheetHold({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    // it does nothing, so a screen reader is not offered it
    excludeFromSemantics: true,
    onTap: () {},
    onSecondaryTap: () {},
    child: Semantics(
      container: true,
      scopesRoute: true,
      explicitChildNodes: true,
      child: child,
    ),
  );
}
