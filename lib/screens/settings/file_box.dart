import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'settings_box.dart';

/// What a list's file holds: a [title], a line for each fact about it, and
/// the [keys] that go on from there.
class FileBox extends StatelessWidget {
  const FileBox({
    super.key,
    required this.title,
    required this.lines,
    required this.keys,
    this.stacks = false,
  });

  final String title;

  /// A name at the left and what is said of it at the right.
  final List<(String, String)> lines;
  final List<Widget> keys;

  /// Puts what is said under the name, for words on a phone.
  final bool stacks;

  @override
  Widget build(BuildContext context) => SettingsBox(
    children: [
      Text(title, style: AppText.label(Tokens.ink, bold: true).wrapped),
      for (final (name, fact) in lines) ...[
        const SizedBox(height: Tokens.space3),
        if (stacks) ...[
          OneLineText(name, style: AppText.label(Tokens.inkSoft)),
          if (fact.isNotEmpty) ...[
            const SizedBox(height: Tokens.space1),
            Text(fact, style: AppText.caption(Tokens.inkMuted).wrapped),
          ],
        ] else
          Row(
            children: [
              Expanded(
                child: CapCenteredText(
                  name,
                  style: AppText.label(Tokens.inkSoft),
                ),
              ),
              const SizedBox(width: Tokens.space4),
              CapCenteredText(
                fact,
                // a count is a number, a reason is words
                style: fact.startsWith(RegExp(r'\d'))
                    ? AppText.tally(Tokens.inkMuted)
                    : AppText.label(Tokens.inkMuted),
              ),
            ],
          ),
      ],
      const SizedBox(height: Tokens.space4),
      Wrap(spacing: Tokens.space3, runSpacing: Tokens.space3, children: keys),
    ],
  );
}
