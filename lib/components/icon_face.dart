import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';

/// What an icon button holds: its icon in the middle of a square a control
/// tall.
class IconFace extends StatelessWidget {
  const IconFace(this.icon, {super.key, required this.color});

  final IconDef icon;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: Tokens.controlHeight,
    child: Center(
      child: AppIcon(icon, size: Tokens.iconSize, color: color),
    ),
  );
}
