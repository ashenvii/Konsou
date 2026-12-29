import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'flat_key.dart';
import 'icon_face.dart';
import 'pressable.dart';

/// A square icon button with a spoken label and a selected look.
class IconSquareButton extends StatelessWidget {
  const IconSquareButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected,
    this.flat = false,
    this.main = false,
    this.corners = Tokens.keyCorners,
    this.onRepeat,
  });

  final IconDef icon;
  final String label;
  final VoidCallback? onPressed;

  /// Whether it is on; null for a key that only does something, which is
  /// not read as off.
  final bool? selected;

  /// Nothing drawn at rest, for one inside a field or on a toast.
  final bool flat;

  /// Solid garnet, as a screen's main action is.
  final bool main;

  /// Square on a side that joins another key.
  final BorderRadius corners;

  /// Steps while held, told how many each time; see `Pressable.onRepeat`.
  final ValueChanged<int>? onRepeat;

  @override
  Widget build(BuildContext context) {
    final on = selected ?? false;
    return Pressable(
      label: label,
      onPressed: onPressed,
      onRepeat: onRepeat,
      selected: selected,
      builder: (context, state) => FlatKey(
        face: !flat,
        on: on,
        main: main,
        corners: corners,
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        child: IconFace(
          icon,
          // off in muted ink, as a disabled button's label is
          color: onPressed == null
              ? Tokens.inkMuted
              : on || main
              ? Tokens.onPop
              : (state.hovered || !flat ? Tokens.ink : Tokens.inkSoft),
        ),
      ),
    );
  }
}
