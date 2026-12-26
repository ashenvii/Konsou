import 'dart:math';

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'floating_panel.dart';
import 'pulled_sheet.dart';
import 'smooth_scroll.dart';

/// [children] one under another, scrolling only when the room they are given
/// is too short: Display, a filter and the Sort key's menu, each in a
/// [PanelFrame]. With [still], a drag does nothing while all of them fit.
class PanelScroll extends StatelessWidget {
  const PanelScroll({
    super.key,
    required this.children,
    this.padding = EdgeInsets.zero,
    this.still = false,
  });

  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  final bool still;

  @override
  Widget build(BuildContext context) {
    return SmoothScroll(
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        physics: still ? const _OnlyPastItsRoom() : null,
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

class _OnlyPastItsRoom extends ScrollPhysics {
  const _OnlyPastItsRoom({super.parent});

  @override
  _OnlyPastItsRoom applyTo(ScrollPhysics? ancestor) =>
      _OnlyPastItsRoom(parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      position.maxScrollExtent > position.minScrollExtent;
}

/// A floating panel [width] wide, or on a [sheet] as wide as the
/// window with its foot above the system bar. [maxHeight] caps its height;
/// with [liftForKeyboard] a sheet also rises over the keyboard, for a panel
/// where something is typed.
class PanelFrame extends StatelessWidget {
  const PanelFrame({
    super.key,
    this.sheet = false,
    this.width = Tokens.popoverWidth,
    this.maxHeight,
    this.liftForKeyboard = false,
    this.gripOver = false,
    required this.child,
  });

  final bool sheet;
  final double width;
  final double? maxHeight;
  final bool liftForKeyboard;

  /// The [sheet]'s grip lies over the top of [child], for one that starts
  /// with a picture.
  final bool gripOver;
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
        child: sheet ? PullArea(child: _gripped()) : child,
      ),
    );
  }

  Widget _gripped() => gripOver
      ? Stack(
          children: [
            child,
            const Positioned(
              left: 0,
              right: 0,
              top: 0,
              child: IgnorePointer(child: SheetGrip()),
            ),
          ],
        )
      : Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const SizedBox(height: SheetGrip.height, child: SheetGrip()),
            Flexible(child: child),
          ],
        );
}
