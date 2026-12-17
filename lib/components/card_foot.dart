import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../library/row_labels.dart';
import 'count_display.dart';
import 'mal_score_line.dart';
import 'season_cap.dart';

/// The row under a card's cover: [facts] at the left, a franchise's season
/// cap and the count at the right. When the row runs out of room a fact gives
/// way whole, the first one first, so the count is never cut or shrunk for
/// them. With [stretch] and no facts the count spans the row. A card whose
/// Display hides episodes has no count ([count] null).
class CardFoot extends StatelessWidget {
  const CardFoot({
    super.key,
    required this.count,
    this.season,
    this.progress,
    this.facts = const [],
    this.stretch = false,
    this.countSize = Tokens.text2,
  });

  final CardCount? count;

  /// The franchise season the card stands for (`LibraryRow.seasonNumber`).
  final int? season;

  /// How much is watched, 0 to 1, as the count's fill; null for none.
  final double? progress;

  /// Small one-line facts in reading order, such as the year and MAL's
  /// score; the first gives way first.
  final List<Widget> facts;

  /// The count spans the row when there are no facts beside it.
  final bool stretch;

  /// The count's numbers' size.
  final double countSize;

  @override
  Widget build(BuildContext context) {
    final count = this.count;
    final season = this.season;
    final spans = stretch && facts.isEmpty;
    Widget? display;
    if (count != null) {
      final countDisplay = CountDisplay.of(
        count,
        size: countSize,
        progress: progress,
      );
      display = Row(
        mainAxisSize: spans ? MainAxisSize.max : MainAxisSize.min,
        children: [
          if (season != null) ...[
            SeasonCap(season),
            const SizedBox(width: Tokens.space2),
          ],
          spans ? Expanded(child: countDisplay) : countDisplay,
        ],
      );
    }
    return SizedBox(
      height: Tokens.cardFootHeight,
      child: Row(
        children: [
          if (facts.isNotEmpty) ...[
            Expanded(child: _Facts(facts)),
            if (display != null) ...[
              const SizedBox(width: Tokens.space2),
              display,
            ],
          ] else if (display != null)
            Expanded(
              child: spans
                  ? display
                  // the count shrinks to fit a card too narrow for it alone
                  : Align(
                      alignment: Alignment.centerRight,
                      child: FittedBox(fit: BoxFit.scaleDown, child: display),
                    ),
            ),
        ],
      ),
    );
  }
}

/// The facts on one line, laid out from the right so the one at the left is
/// the one that wraps onto the clipped second line, and so gives way first.
class _Facts extends StatelessWidget {
  const _Facts(this.facts);

  final List<Widget> facts;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: MalScoreLine.heightFor(MediaQuery.textScalerOf(context)),
      child: Wrap(
        textDirection: TextDirection.rtl,
        alignment: WrapAlignment.end,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Tokens.space3,
        clipBehavior: Clip.hardEdge,
        children: facts.reversed.toList(),
      ),
    );
  }
}
