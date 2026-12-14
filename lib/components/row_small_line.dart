import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/score_star.dart';
import '../library/row_labels.dart';

/// The small line under a row's name: "TV · 2023" (the Library list gives
/// what has no column of its own). Where the MAL column has no room, MAL's
/// score joins it, "TV · ★ 9.29", and then your score in pop, as a card
/// draws it. One line of text, so on a very small row it ends in an ellipsis
/// like the name.
class RowSmallLine extends StatelessWidget {
  const RowSmallLine(
    this.text, {
    super.key,
    this.withScore = false,
    this.malScore,
    this.yourScore,
  });

  final String text;
  final bool withScore;
  final double? malScore;
  final int? yourScore;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption(Tokens.inkMuted);
    return Text.rich(
      TextSpan(
        style: style,
        children: [
          // an empty line is a space, so it keeps the height of a full one and
          // the name above it stays put whatever the columns (DECISIONS
          // "Row text")
          TextSpan(
            text: text.isEmpty && !withScore && yourScore == null
                ? '\u00A0'
                : text,
          ),
          if (withScore) ...[
            if (text.isNotEmpty) const TextSpan(text: partsDot),
            const WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: ScoreStar(size: Tokens.text1, color: Tokens.star),
            ),
            TextSpan(
              text: ' ${formatMalScore(malScore)}',
              style: AppText.tally(Tokens.ink, size: Tokens.text1),
            ),
          ],
          if (yourScore case final score?) ...[
            if (text.isNotEmpty || withScore) const TextSpan(text: partsDot),
            TextSpan(
              text: '$score',
              style: AppText.tally(Tokens.pop, size: Tokens.text1),
            ),
          ],
        ],
      ),
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
    );
  }
}
