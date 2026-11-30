import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'pressable.dart';

/// The well an on or off choice sits in: a hairline, ringed brighter when
/// [lit], pop when [on]. A chip and a filter dropdown share it.
BoxDecoration choiceDecoration({required bool on, required bool lit}) =>
    BoxDecoration(
      color: on ? Tokens.pop : Tokens.wellFill,
      borderRadius: Tokens.keyCorners,
      border: Border.all(
        color: on ? Tokens.pop : (lit ? Tokens.inkMuted : Tokens.line),
      ),
    );

/// The text colour on [choiceDecoration].
Color choiceInk({required bool on, required bool lit}) =>
    on ? Tokens.onPop : (lit ? Tokens.ink : Tokens.inkMuted);

/// A small choice that is on or off, as the Display panel's Properties chips
/// are: a well with a hairline, pop when on.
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
        final lit = state.hovered || state.focused;
        final color = choiceInk(on: on, lit: lit);
        return Container(
          height: Tokens.chipHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space2),
          decoration: choiceDecoration(on: on, lit: lit),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              CapCenteredText(label, style: AppText.caption(color)),
              if (trailing != null) ...[
                const SizedBox(width: Tokens.space1),
                trailing!(color),
              ],
            ],
          ),
        );
      },
    );
  }
}
