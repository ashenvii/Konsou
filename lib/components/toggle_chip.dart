import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'measure_text.dart';
import 'flat_key.dart';
import 'pressable.dart';
import 'touch_target.dart';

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

  static const _padding = EdgeInsets.symmetric(horizontal: Tokens.space2);

  /// How wide a chip with [label] and no [trailing] is drawn.
  static double widthOf(String label, TextScaler textScaler) =>
      _padding.horizontal +
      measureText(
        label,
        AppText.caption(Tokens.ink),
        textScaler: textScaler,
      ).width.ceilToDouble();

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
            height: Tokens.controlHeight,
            // as wide as a finger's target, so a row of them starts at its edge
            constraints: TouchTarget.active
                ? const BoxConstraints(minWidth: Tokens.touchTarget)
                : null,
            padding: _padding,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // a long label ends in an ellipsis where the chip runs out of room
                Flexible(
                  child: CapCenteredText(label, style: AppText.caption(color)),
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
