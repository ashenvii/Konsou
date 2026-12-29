import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'pressable.dart';
import 'touch_target.dart';

/// The words on a chip: larger under a finger.
TextStyle getChipStyle(Color color) => TouchTarget.active
    ? AppText.label(color, size: Tokens.touchChipText)
    : AppText.caption(color);

/// A small choice that is on or off, as the Display panel's Properties chips
/// are, garnet when on.
class ToggleChip extends StatelessWidget {
  const ToggleChip({
    super.key,
    required this.label,
    required this.on,
    required this.onPressed,
    this.spokenLabel,
    this.trailing,
  });

  final String label;
  final bool on;

  /// Null turns it off, muted.
  final VoidCallback? onPressed;

  /// What a screen reader says, when it needs more than [label].
  final String? spokenLabel;

  /// Drawn after the label, given the label's colour.
  final Widget Function(Color color)? trailing;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: spokenLabel ?? label,
      selected: on,
      onPressed: onPressed,
      builder: (context, state) {
        final color = on
            ? Tokens.onPop
            : onPressed == null
            ? Tokens.inkMuted
            : Tokens.ink;
        return FlatKey(
          words: true,
          face: true,
          on: on,
          lit: state.hovered || state.focused,
          sunk: state.pressed,
          child: Container(
            height: TouchTarget.keyHeight,
            // as wide as a finger's target, so a row of them starts at its edge
            constraints: TouchTarget.active
                ? const BoxConstraints(minWidth: Tokens.touchTarget)
                : null,
            padding: EdgeInsets.symmetric(
              horizontal: TouchTarget.active ? Tokens.space3 : Tokens.space2,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // a long label ends in an ellipsis where the chip runs out of
                // room
                Flexible(
                  child: CapCenteredText(label, style: getChipStyle(color)),
                ),
                if (trailing != null) ...[
                  const SizedBox(width: Tokens.space1),
                  trailing!(color),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
