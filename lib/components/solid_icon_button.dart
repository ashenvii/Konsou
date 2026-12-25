import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'icon_face.dart';
import 'solid_key.dart';

/// A square icon key on a dark ground of its own, a [SolidKey].
class SolidIconButton extends StatelessWidget {
  const SolidIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconDef icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => SolidKey(
    label: label,
    onPressed: onPressed,
    child: IconFace(icon, color: Tokens.ink),
  );
}
