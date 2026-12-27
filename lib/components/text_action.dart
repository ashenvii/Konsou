import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'measure_text.dart';
import 'pressable.dart';
import 'touch_target.dart';

/// A button that is only text, optionally quiet.
class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.quiet = false,
    this.bold = true,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool quiet;

  /// Off for the lesser of two, as Cancel beside Done.
  final bool bold;

  static TextStyle _style(Color color, {bool bold = true}) =>
      AppText.label(color, bold: bold);

  /// How wide one with [label] is at this text size.
  static double widthFor(String label, TextScaler textScaler) =>
      Tokens.space3 * 2 +
      measureText(
        label,
        _style(Tokens.ink),
        textScaler: textScaler,
      ).width.ceilToDouble();

  @override
  Widget build(BuildContext context) {
    return Pressable(
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        words: true,
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        child: Container(
          height: TouchTarget.keyHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
          // as wide as its label, wherever it is put
          child: Center(
            widthFactor: 1,
            child: CapCenteredText(
              label,
              style: _style(
                onPressed == null
                    ? Tokens.inkMuted
                    // garnet is too faint on the hover's grey
                    : (quiet || state.hovered || state.pressed
                          ? Tokens.ink
                          : Tokens.pop),
                bold: bold,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
