import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// A one pixel divider. On the page it is [Tokens.line]; in a panel or a
/// frame it takes the edge's own color ([Hairline.inPanel]).
class Hairline extends StatelessWidget {
  const Hairline({super.key}) : inPanel = false;

  const Hairline.inPanel({super.key}) : inPanel = true;

  final bool inPanel;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 1,
    child: ColoredBox(color: inPanel ? Tokens.panelEdge : Tokens.line),
  );
}
