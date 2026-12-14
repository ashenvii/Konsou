import 'package:flutter/widgets.dart';

import 'hover_tip.dart';
import 'measure_text.dart';
import 'one_line_text.dart';
import 'popover_placement.dart';

/// [OneLineText] that says itself whole in a [HoverTip] under it when it does
/// not fit and ends in dots (DECISIONS "Row text"). Text that fits has no tip.
/// On touch there is no hover: a row's long press opens its quick panel,
/// which shows the whole name.
///
/// With [shorter], the text first gives way to the longest of them that fits;
/// the tip then still says the whole text.
class TippedText extends StatelessWidget {
  const TippedText(
    this.text, {
    super.key,
    required this.style,
    this.shorter = const [],
  });

  final String text;
  final TextStyle style;

  /// What [text] gives way to, longest first, when it has not the room.
  final List<String> shorter;

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        bool fits(String line) =>
            measureText(line, style, textScaler: textScaler).width <=
            constraints.maxWidth + 0.5;
        final shown = [
          text,
          ...shorter,
        ].firstWhere(fits, orElse: () => shorter.isEmpty ? text : shorter.last);
        return HoverTip(
          label: text,
          place: placePopover,
          enabled: shown != text || !fits(shown),
          child: OneLineText(shown, style: style),
        );
      },
    );
  }
}
