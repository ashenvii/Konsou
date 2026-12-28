import 'dart:math';

import 'package:flutter/widgets.dart';

import 'word_icon.dart';
import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'measure_text.dart';

/// A small label on a surface block: a type over a cover, a season, a
/// studio or a genre at the top of the Detail page, a status beside a name.
/// An [icon] goes before the text in [iconColor], and the text is centred on
/// it. A [tinted] tag sits on the pop wash a count fills with ([Tokens.popWash]), to mark the
/// state of the thing it names; its text stays in [color], as pop on the wash
/// is only 3.7:1.
class Tag extends StatelessWidget {
  const Tag(
    this.text, {
    super.key,
    this._color,
    this.icon,
    this._iconColor,
    this.tinted = false,
    this.fill,
  });

  final String text;
  Color get color => _color ?? Tokens.inkSoft;
  final Color? _color;
  final IconDef? icon;
  Color get iconColor => _iconColor ?? Tokens.pop;
  final Color? _iconColor;
  final bool tinted;

  /// A ground of its own, such as pop for a tag that must stand out; [color]
  /// is then the ink that reads on it.
  final Color? fill;

  /// A tag's height with an icon: the icon or its words, whichever is taller
  /// at [textScaler], and a step above and below.
  static double heightWithIcon(TextScaler textScaler) =>
      max(WordIcon.sizeFor(textScaler), textScaler.scale(Tokens.text1)) +
      2 * Tokens.space1;

  /// How wide a tag of [text] with an icon is at [textScaler].
  static double widthWithIcon(String text, TextScaler textScaler) =>
      2 * Tokens.space2 +
      WordIcon.sizeFor(textScaler) +
      Tokens.space1 +
      measureText(
        text,
        AppText.caption(Tokens.ink, bold: true),
        textScaler: textScaler,
      ).width;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption(color, bold: true);
    final icon = this.icon;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space2,
        vertical: Tokens.space1,
      ),
      color: fill ?? (tinted ? Tokens.popWash : Tokens.surface),
      child: icon == null
          ? CapCenteredText(text, style: style)
          : Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                WordIcon(icon, color: iconColor),
                const SizedBox(width: Tokens.space1),
                CapCenteredText(text, style: style),
              ],
            ),
    );
  }
}
