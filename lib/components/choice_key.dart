import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'pressable.dart';
import 'raised_key.dart';

/// One of a few raised keys that pick between choices, the picked one pop:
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
      builder: (context, state) => RaisedKey(
        primary: on,
        lit: state.hovered && !on,
        sunk: state.pressed,
        child: SizedBox(
          height: Tokens.controlHeight,
          child: Center(
            child: CapCenteredText(
              label,
              style: AppText.label(on ? Tokens.onPop : Tokens.inkSoft),
            ),
          ),
        ),
      ),
    );
  }
}
