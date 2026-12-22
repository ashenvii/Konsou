import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'pressable.dart';
import 'flat_key.dart';

/// One of a few keys that pick between choices, the picked one garnet:
/// Display's Row height, the Sort menu's two orders.
class ChoiceKey extends StatelessWidget {
  const ChoiceKey({
    super.key,
    required this.label,
    required this.on,
    required this.onPressed,
  });

  final String label;
  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      selected: on,
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        face: true,
        on: on,
        lit: state.hovered,
        sunk: state.pressed,
        child: SizedBox(
          height: Tokens.controlHeight,
          child: Center(
            child: CapCenteredText(
              label,
              style: AppText.label(on ? Tokens.onPop : Tokens.ink),
            ),
          ),
        ),
      ),
    );
  }
}
