import 'package:flutter/painting.dart';

import 'tokens.dart';

/// The text styles, built from the tokens.
abstract final class AppText {
  // from the font files: how much of a line is over the baseline, and how
  // tall the capitals are
  static const _sansShape = (over: 0.7067, capitals: 0.733);
  static const _labelShape = (over: 0.7631, capitals: 0.7);
  static const _monoShape = (over: 0.7853, capitals: 0.7);

  /// The whole pixels to move text down so its capitals centre on their box,
  /// for the eye. The line box is centred already, but the capitals are not.
  static double capDrop(
    TextStyle style, {
    TextScaler textScaler = TextScaler.noScaling,
  }) {
    final shape = switch (style.fontFamily) {
      Tokens.sans => _sansShape,
      Tokens.label => _labelShape,
      _ => _monoShape,
    };
    final size = textScaler.scale(style.fontSize ?? Tokens.text2);
    final line = size * (style.height ?? 1);
    // letters are drawn on whole pixels
    final baseline = (line * shape.over).roundToDouble();
    final capitals = baseline - size * shape.capitals / 2;
    return (line / 2 - capitals).roundToDouble();
  }

  // Chakra Petch has no kana or kanji; those fall back to Plex Sans JP.
  static const _labelFallback = [Tokens.sans];

  /// A plain label is Plex Sans JP; a bold one (buttons, tabs, titles) is
  /// Chakra Petch, its one weight, tracked by its [size].
  static TextStyle label(
    Color color, {
    bool bold = false,
    double size = Tokens.text2,
  }) => bold
      ? TextStyle(
          fontFamily: Tokens.label,
          fontFamilyFallback: _labelFallback,
          fontWeight: FontWeight.w600,
          fontSize: size,
          letterSpacing: size * Tokens.labelTracking,
          height: 1,
          color: color,
        )
      : TextStyle(
          fontFamily: Tokens.sans,
          fontWeight: FontWeight.w400,
          fontSize: size,
          height: 1,
          color: color,
        );

  /// The start of a name word the person typed, over a [label]: Plex Sans JP
  /// Bold, so the match shows in the name.
  static const typedMatch = TextStyle(fontWeight: FontWeight.w700);

  /// Like [label] but for text that may wrap onto more lines.
  static TextStyle paragraph(Color color) => TextStyle(
    fontFamily: Tokens.sans,
    fontSize: Tokens.text2,
    color: color,
  ).wrapped;

  /// Running text of more than a line or two, such as a synopsis, on a roomier
  /// line than [paragraph].
  static TextStyle prose(Color color) =>
      paragraph(color).copyWith(height: Tokens.lineHeightProse);

  /// A page or section title: a bold [label] one size up.
  static TextStyle get heading =>
      label(Tokens.ink, bold: true, size: Tokens.text3);

  /// Small text under or beside a label. A bold one is Plex Sans JP Bold.
  static TextStyle caption(Color color, {bool bold = false}) => TextStyle(
    fontFamily: Tokens.sans,
    fontWeight: bold ? FontWeight.w700 : null,
    fontSize: Tokens.text1,
    height: 1,
    color: color,
  );

  /// Every number. Share Tech Mono has one weight, so a count stands out by
  /// its colour, not by bold.
  static TextStyle tally(Color color, {double size = Tokens.text2}) =>
      TextStyle(
        fontFamily: Tokens.mono,
        // Share Tech Mono has no arrows
        fontFamilyFallback: const [Tokens.sans],
        fontSize: size,
        height: 1,
        color: color,
      );
}

/// Any style on the taller line height, for text that may wrap onto more
/// lines.
extension WrappedText on TextStyle {
  /// Rounded to an even number of pixels a line (16, 22, 28), so what stands
  /// under or beside the text never starts on half a pixel and blurs.
  TextStyle get wrapped {
    final size = fontSize ?? Tokens.text2;
    return copyWith(
      height: (size * Tokens.lineHeightWrapped / 2).round() * 2 / size,
    );
  }
}
