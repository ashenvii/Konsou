import 'package:flutter/widgets.dart';

import 'floating_panel.dart';
import 'smooth_scroll.dart';

/// A floating panel as wide as a popover, its [children] one under another,
/// scrolling only when the room it is given is too short: Display, a filter
/// and the Sort key's menu.
class PanelColumn extends StatelessWidget {
  const PanelColumn({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return FloatingPanel(
      child: SizedBox(
        width: FloatingPanel.widthFor(MediaQuery.textScalerOf(context)),
        child: SmoothScroll(
          builder: (context, controller) => SingleChildScrollView(
            controller: controller,
            padding: padding,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
