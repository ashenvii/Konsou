import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'flat_key.dart';
import 'pressable.dart';
import 'raised_key.dart';

/// A square icon button with a spoken label and a selected look.
class IconSquareButton extends StatelessWidget {
  const IconSquareButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.selected,
    this.flat = false,
    this.corners = Tokens.keyCorners,
    this.onRepeat,
  });

  final IconDef icon;
  final String label;
  final VoidCallback? onPressed;

  /// Whether it is on; null for a key that only does something, which is
  /// not read as off.
  final bool? selected;

  /// A flat tool, drawn only under the pointer, instead of a raised key.
  final bool flat;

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
      // a raised key; the selected one (the view showing) stays pressed in
      builder: (context, state) {
        final face = SizedBox.square(
          dimension: Tokens.controlHeight,
          child: Center(
            child: AppIcon(
              icon,
              size: Tokens.iconSize,
              // off in muted ink, as a disabled button's label is
              color: onPressed == null
                  ? Tokens.inkMuted
                  : on
                  ? Tokens.pop
                  : (state.hovered
                        ? Tokens.ink
                        : (flat ? Tokens.inkSoft : Tokens.inkMuted)),
            ),
          ),
        );
        if (flat) {
          return FlatKey(
            lit: state.hovered || state.focused,
            sunk: state.pressed,
            child: face,
          );
        }
        return RaisedKey(
          corners: corners,
          lit: state.hovered && !on,
          sunk: on || state.pressed,
          child: face,
        );
      },
    );
  }
}
