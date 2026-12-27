import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/count_format.dart';
import 'app_checkbox.dart';
import 'cap_centered_text.dart';
import 'pressable.dart';
import 'row_glide.dart';
import 'touch_target.dart';

/// A row that is one checkbox, the whole row the control: a genre in the
/// filters, a choice in a question. [count] stands at its end.
class CheckRow extends StatelessWidget {
  const CheckRow({
    super.key,
    required this.label,
    required this.checked,
    required this.onPressed,
    this.count,
    bool? inset,
  }) : inset = inset ?? count != null;

  final String label;
  final bool checked;

  /// Null turns it off, muted.
  final VoidCallback? onPressed;

  /// How many titles it would show.
  final int? count;

  /// Stands in from the panel's edges, for a row that is as wide as it.
  final bool inset;

  // wraps in a narrow sheet with large text
  static TextStyle get _style => AppText.label(Tokens.ink).wrapped;
  static TextStyle get _offStyle => AppText.label(Tokens.inkMuted).wrapped;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: count == null ? label : '$label, ${formatCount(count!)}',
      checked: checked,
      onPressed: onPressed,
      // the label above says it all, once
      builder: (context, state) => RowGlide(
        on: state.hovered || state.focused,
        child: ExcludeSemantics(
          child: Container(
            constraints: BoxConstraints(minHeight: TouchTarget.keyHeight),
            padding: EdgeInsets.symmetric(
              horizontal: inset ? Tokens.space4 : 0,
            ),
            child: Row(
              children: [
                // the box only shows the state
                IgnorePointer(
                  child: ExcludeFocus(
                    child: AppCheckbox(
                      value: checked ? CheckValue.checked : CheckValue.empty,
                      onChanged: (_) {},
                    ),
                  ),
                ),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: Text(
                    label,
                    style: onPressed == null ? _offStyle : _style,
                  ),
                ),
                if (count case final count?) ...[
                  const SizedBox(width: Tokens.space3),
                  CapCenteredText(
                    formatCount(count),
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
