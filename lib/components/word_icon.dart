import 'dart:math';

import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'touch_target.dart';

/// An icon beside words. It grows with them when the text is set large, up to
/// what a key has room for.
class WordIcon extends StatelessWidget {
  const WordIcon(this.icon, {super.key, required this.color});

  /// At the end of a row that opens something, brighter while that is [lit].
  WordIcon.atEnd(this.icon, {super.key, required bool lit})
    : color = lit ? Tokens.ink : Tokens.inkMuted;

  final IconDef icon;
  final Color color;

  /// How wide it is beside words at [textScaler].
  static double sizeFor(TextScaler textScaler) {
    final grown =
        Tokens.iconSize * textScaler.scale(Tokens.text2) / Tokens.text2;
    return min(
      max(Tokens.iconSize, grown.roundToDouble()),
      TouchTarget.keyHeight - 2 * Tokens.space1,
    );
  }

  @override
  Widget build(BuildContext context) => AppIcon(
    icon,
    size: sizeFor(MediaQuery.textScalerOf(context)),
    color: color,
  );
}
