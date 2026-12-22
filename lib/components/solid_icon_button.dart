import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'icon_face.dart';
import 'pressable.dart';
import 'flat_key.dart';

/// A square icon key on a dark ground of its own, for a control that has to
/// stand out over pictures or a busy page.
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
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        face: true,
        overPicture: true,
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        child: IconFace(icon, color: Tokens.ink),
      ),
    );
  }
}
