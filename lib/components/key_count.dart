import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';

/// A small pop count, always the real number; the badge grows to fit it.
/// [onAccent] is for a badge on a pop fill, where pop would vanish: it
/// turns dark with a pop number.
class KeyCount extends StatelessWidget {
  const KeyCount(this.count, {super.key, this.onAccent = false});

  final int count;
  final bool onAccent;

  @override
  Widget build(BuildContext context) {
    final text = '$count';
    return Semantics(
      label: '$count',
      excludeSemantics: true,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: Tokens.keyCountSize,
          minHeight: Tokens.keyCountSize,
          maxHeight: Tokens.keyCountSize,
        ),
        child: ColoredBox(
          color: onAccent ? Tokens.onPop : Tokens.popFill,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space1),
            child: Center(
              widthFactor: 1,
              // The badge is a fixed 16 tall, so its digits do not scale with
              // the system text size.
              child: MediaQuery.withNoTextScaling(
                child: CapCenteredText(
                  text,
                  style: AppText.tally(
                    onAccent ? Tokens.popFill : Tokens.onPop,
                    size: Tokens.text1,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
