import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'measure_text.dart';
import 'pressable.dart';

/// The well an on or off choice sits in: a hairline, ringed brighter when
/// [lit], pop when [on]. A chip and a filter dropdown share it.
BoxDecoration buildChoiceDecoration({required bool on, required bool lit}) =>
    BoxDecoration(
      color: on ? Tokens.pop : Tokens.wellFill,
      borderRadius: Tokens.keyCorners,
      border: Border.all(
        color: on ? Tokens.pop : (lit ? Tokens.inkMuted : Tokens.line),
      ),
    );

/// The text colour on [buildChoiceDecoration].
Color getChoiceInk({required bool on, required bool lit}) =>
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

  static const _padding = EdgeInsets.symmetric(horizontal: Tokens.space2);

  /// How wide a chip with [label] and no [trailing] is drawn: its padding,
  /// its hairline and the label, both sides.
  static double widthOf(String label, TextScaler textScaler) =>
      _padding.horizontal +
      buildChoiceDecoration(on: false, lit: false).padding.horizontal +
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
        final lit = state.hovered || state.focused;
        final color = getChoiceInk(on: on, lit: lit);
        return Container(
          height: Tokens.controlHeight,
          padding: _padding,
          decoration: buildChoiceDecoration(on: on, lit: lit),
          child: Row(
            mainAxisSize: MainAxisSize.min,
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
        );
      },
    );
  }
}
