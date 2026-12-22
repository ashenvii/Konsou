import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'app_checkbox.dart';
import 'cap_centered.dart';
import 'cap_centered_text.dart';
import 'pressable.dart';
import 'row_glide.dart';

/// A row that is one checkbox, the whole row the control: a genre in the
/// filters, a choice in a question. [count] stands at its end.
class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.label,
    required this.checked,
    required this.onPressed,
    this.count,
  });

  final String label;
  final bool checked;
  final VoidCallback onPressed;

  /// How many titles it would show.
  final int? count;

  // wraps in a narrow sheet with large text
  static final _style = AppText.label(Tokens.ink).wrapped;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: count == null ? label : '$label, $count',
      checked: checked,
      onPressed: onPressed,
      // the label above says it all, once
      builder: (context, state) => RowGlide(
        on: state.hovered || state.focused,
        child: ExcludeSemantics(
          child: Container(
            constraints: const BoxConstraints(minHeight: Tokens.controlHeight),
            padding: EdgeInsets.symmetric(
              horizontal: count == null ? Tokens.space2 : Tokens.space4,
            ),
            child: Row(
              children: [
                // the box only shows the state
                IgnorePointer(
                  child: AppCheckbox(
                    value: checked ? CheckValue.checked : CheckValue.empty,
                    onChanged: (_) {},
                  ),
                ),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: CapCentered(
                    style: _style,
                    child: Text(label, style: _style),
                  ),
                ),
                if (count case final count?) ...[
                  const SizedBox(width: Tokens.space3),
                  CapCenteredText(
                    '$count',
                    style: AppText.tally(Tokens.inkMuted),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
