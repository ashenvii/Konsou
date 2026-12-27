import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'held_lines.dart';
import 'measure_text.dart';

/// A card's name: two lines at most, cut with an ellipsis, and always the
/// height of two lines so the lines under it meet across a row of cards.
/// [loading] shows its loading bars.
class CardName extends StatelessWidget {
  const CardName(
    this.name, {
    super.key,
    this.loading = false,
    this.held = true,
    this.large = false,
  });

  final String name;
  final bool loading;

  /// Off where nothing lines up under it: a short name takes one line.
  final bool held;

  /// A heading's size, on a card with the room for it.
  final bool large;

  static TextStyle get _small => AppText.label(Tokens.ink, bold: true).wrapped;
  static TextStyle get _large => AppText.heading.wrapped;

  /// The height it always takes, for a grid that sizes its cells ahead.
  static double heightFor(TextScaler textScaler, {bool large = false}) =>
      measureText(
        '\n',
        large ? _large : _small,
        textScaler: textScaler,
        maxLines: 2,
      ).height;

  @override
  Widget build(BuildContext context) {
    final style = large ? _large : _small;
    return held || loading
        ? HeldLines(name, lines: 2, style: style, loading: loading)
        : Text(
            name,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: style,
          );
  }
}
