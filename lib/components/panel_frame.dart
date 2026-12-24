import 'dart:math';

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'floating_panel.dart';
import 'smooth_scroll.dart';

/// [children] one under another, scrolling only when the room they are given
/// is too short: Display, a filter and the Sort key's menu, each in a
/// [PanelFrame].
class PanelScroll extends StatelessWidget {
  const PanelScroll({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return SmoothScroll(
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        padding: padding,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: children,
        ),
      ),
    );
  }
}

/// A floating panel [width] wide, or on a [sheet] as wide as the
/// window with its foot above the system bar. [maxHeight] caps its height;
/// with [liftForKeyboard] a sheet also rises over the keyboard, for a panel
/// where a name is typed.
class PanelFrame extends StatelessWidget {
  const PanelFrame({
    super.key,
    this.sheet = false,
    this.width = Tokens.popoverWidth,
    this.maxHeight,
    this.liftForKeyboard = false,
    required this.child,
  });

  final bool sheet;
  final double width;
  final double? maxHeight;
  final bool liftForKeyboard;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final bar = MediaQuery.viewPaddingOf(context).bottom;
    return FloatingPanel(
      child: Container(
        width: sheet
            ? double.infinity
            : FloatingPanel.widthFor(
                MediaQuery.textScalerOf(context),
                width: width,
              ),
        constraints: maxHeight == null
            ? null
            : BoxConstraints(maxHeight: maxHeight!),
        padding: sheet
            ? EdgeInsets.only(
                bottom: liftForKeyboard
                    ? max(bar, MediaQuery.viewInsetsOf(context).bottom)
                    : bar,
              )
            : null,
        child: child,
      ),
    );
  }
}
