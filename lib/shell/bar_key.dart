import 'package:flutter/widgets.dart';

import '../components/flat_key.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';

/// One icon key in the title bar: a flat key a control tall, centred in a slot
/// as tall as the bar. The window buttons and Support are all this.
class BarKey extends StatelessWidget {
  const BarKey({
    super.key,
    required this.icon,
    required this.color,
    required this.lit,
    required this.sunk,
    this.tint = Tokens.ink,
    this.litAlpha = Tokens.flatHoverAlpha,
    this.sunkAlpha = Tokens.flatPressAlpha,
  });

  final IconDef icon;
  final Color color;
  final bool lit;
  final bool sunk;
  final Color tint;
  final double litAlpha;
  final double sunkAlpha;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: Tokens.windowButtonWidth,
      height: Tokens.barHeight,
      child: Center(
        child: SizedBox(
          width: Tokens.windowKeyWidth,
          height: Tokens.windowKeyHeight,
          child: FlatKey(
            lit: lit,
            sunk: sunk,
            tint: tint,
            litAlpha: litAlpha,
            sunkAlpha: sunkAlpha,
            child: Center(
              child: AppIcon(icon, size: Tokens.iconSize, color: color),
            ),
          ),
        ),
      ),
    );
  }
}
