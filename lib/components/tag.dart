import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';

/// A small label on a surface block: a type over a cover, a season, a
/// studio or a genre at the top of the Detail page, a status beside a name.
class Tag extends StatelessWidget {
  const Tag(this.text, {super.key, this._color, this.fill});

  final String text;
  Color get color => _color ?? Tokens.inkSoft;
  final Color? _color;

  /// A ground of its own, such as pop for a tag that must stand out; [color]
  /// is then the ink that reads on it.
  final Color? fill;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(
      horizontal: Tokens.space2,
      vertical: Tokens.space1,
    ),
    color: fill ?? Tokens.surface,
    child: CapCenteredText(text, style: AppText.caption(color, bold: true)),
  );
}
