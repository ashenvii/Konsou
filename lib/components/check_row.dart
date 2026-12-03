import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'app_checkbox.dart';
import 'cap_centered_text.dart';
import 'hover_mark.dart';
import 'pressable.dart';

/// A row that is one checkbox, the whole row the control: Your score's
/// Unrated only.
class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.label,
    required this.checked,
    required this.onPressed,
  });

  final String label;
  final bool checked;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      checked: checked,
      onPressed: onPressed,
      builder: (context, state) => HoverMark(
        on: state.hovered || state.focused,
        corners: Tokens.coverCorners,
        child: Container(
          height: Tokens.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space2),
          child: Row(
            children: [
              // the box only shows the state
              ExcludeSemantics(
                child: IgnorePointer(
                  child: AppCheckbox(
                    value: checked ? CheckValue.checked : CheckValue.empty,
                    onChanged: (_) {},
                  ),
                ),
              ),
              const SizedBox(width: Tokens.space3),
              Flexible(
                child: CapCenteredText(label, style: AppText.label(Tokens.ink)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
