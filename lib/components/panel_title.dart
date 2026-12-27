import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'touch_target.dart';

/// A bold title in a panel with what it holds at its right, one height with
/// or without that, so nothing moves when it comes or goes.
class PanelTitle extends StatelessWidget {
  const PanelTitle(
    this.title, {
    super.key,
    this.leading,
    this.trailing = const [],
  });

  final String title;
  final Widget? leading;
  final List<Widget> trailing;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: BoxConstraints(minHeight: TouchTarget.keyHeight),
    child: Row(
      children: [
        if (leading case final leading?) ...[
          leading,
          const SizedBox(width: Tokens.space1),
        ],
        Expanded(
          child: CapCenteredText(
            title,
            style: AppText.label(Tokens.ink, bold: true),
          ),
        ),
        ...trailing,
      ],
    ),
  );
}
