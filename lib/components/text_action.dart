import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'hover_mark.dart';
import 'measure_text.dart';
import 'pressable.dart';

/// A button that is only text, optionally quiet.
class TextAction extends StatelessWidget {
  const TextAction({
    super.key,
    required this.label,
    required this.onPressed,
    this.quiet = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool quiet;

  static TextStyle _style(Color color) => AppText.label(color, bold: true);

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
      builder: (context, state) => HoverMark(
        on: state.hovered,
        corners: Tokens.keyCorners,
        child: Container(
          height: Tokens.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
          // as wide as its label, wherever it is put
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: _style(
                onPressed == null
                    ? Tokens.inkMuted
                    : (quiet ? Tokens.ink : Tokens.pop),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
