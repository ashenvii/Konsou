import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/count_format.dart';
import 'cap_centered_text.dart';
import 'hairline.dart';

/// The heading over a group of rows, with a hairline out to the edge and how
/// many rows the group holds when [count] is given.
class GroupHeading extends StatelessWidget {
  const GroupHeading(this.text, {super.key, this.count});

  final String text;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption(Tokens.inkMuted).wrapped;
    return Row(
      children: [
        CapCenteredText(text, style: style),
        if (count case final count?) ...[
          const SizedBox(width: Tokens.space2),
          CapCenteredText(formatCount(count), style: style),
        ],
        const SizedBox(width: Tokens.space3),
        const Expanded(child: Hairline()),
      ],
    );
  }
}
