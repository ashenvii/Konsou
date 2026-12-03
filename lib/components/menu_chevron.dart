import 'dart:math' show pi;

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import 'spring_to.dart';

/// The chevron after the label of something that opens a menu. It turns up
/// while the menu is [open].
class MenuChevron extends StatelessWidget {
  const MenuChevron({super.key, required this.color, this.open = false});

  final Color color;
  final bool open;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: Tokens.space2),
      // on the popovers' spring, so it turns in step with the menu growing
      // under it and turns straight back on a click mid way
      child: SpringTo(
        value: open ? 0.5 : 0,
        response: Tokens.popoverOpenResponse,
        builder: (context, turns, child) =>
            Transform.rotate(angle: turns * 2 * pi, child: child),
        child: AppIcon(
          AppIcons.chevronDown,
          size: Tokens.iconSize,
          color: color,
        ),
      ),
    );
  }
}
