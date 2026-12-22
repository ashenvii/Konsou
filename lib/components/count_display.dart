import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../library/row_labels.dart';
import 'sunk_decoration.dart';

/// A number pair in one sunk display, "4 / 12", like the Detail page's
/// episode display but with no glow. The slash and a unit ("ep", "seasons")
/// are muted. With no [done] it shows the [total] alone: "12 ep". Given more
/// width than its numbers need, it takes it and centres them.
class CountDisplay extends StatelessWidget {
  const CountDisplay({super.key, required this.total, this.done, this.unit});

  /// A card's or row's count (`countCard`).
  factory CountDisplay.of(CardCount count, {Key? key}) => CountDisplay(
    key: key,
    done: count.done,
    total: count.total,
    unit: count.unit,
  );

  final String? done;
  final String total;
  final String? unit;

  @override
  Widget build(BuildContext context) {
    final done = this.done;
    final unit = this.unit;
    final ink = AppText.tally(Tokens.ink);
    final muted = AppText.tally(Tokens.inkMuted);
    final small = AppText.tally(Tokens.inkMuted, size: Tokens.text1);
    final spoken = switch ((done, unit)) {
      (null, null) => total,
      (null, final unit?) => '$total $unit',
      (final done?, null) => '$done of $total episodes',
      (final done?, final unit?) => '$done of $total $unit',
    };
    final numbers = Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space1,
        vertical: Tokens.displayInset,
      ),
      child: Text.rich(
        TextSpan(
          children: [
            if (done != null) ...[
              TextSpan(text: done, style: ink),
              TextSpan(text: ' / ', style: muted),
            ],
            TextSpan(text: total, style: ink),
            if (unit != null) TextSpan(text: ' $unit', style: small),
          ],
        ),
        maxLines: 1,
        softWrap: false,
      ),
    );
    final display = DecoratedBox(
      decoration: sunkDisplay,
      child: Center(widthFactor: 1, heightFactor: 1, child: numbers),
    );
    return Semantics(label: spoken, excludeSemantics: true, child: display);
  }
}
