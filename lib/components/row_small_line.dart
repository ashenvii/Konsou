import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/score_star.dart';
import '../library/row_labels.dart';
import '../library/entry_status.dart';
import 'one_line_text.dart';
import 'score_tip.dart';

/// The small line under a row's name: "TV · 2023" (the Library list gives
/// what has no column of its own). Where the MAL column has no room, MAL's
/// score joins it, "TV · ★ 9.29", and then your score in pop, as a card
/// draws it. On a small row the words end in an ellipsis and the scores
/// stay whole.
class RowSmallLine extends StatelessWidget {
  const RowSmallLine(
    this.text, {
    super.key,
    this.status,
    this.withScore = false,
    this.malScore,
    this.yourScore,
  });

  final String text;

  /// Leads the line in words, green once completed.
  final EntryStatus? status;
  final bool withScore;
  final double? malScore;
  final int? yourScore;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption(Tokens.inkMuted);
    final status = this.status;
    final words = OneLineText.rich(
      TextSpan(
        style: style,
        children: [
          if (status != null)
            TextSpan(
              text: status.label,
              style: AppText.caption(
                status == EntryStatus.completed ? Tokens.live : Tokens.inkSoft,
              ),
            ),
          if (status != null && text.isNotEmpty) const TextSpan(text: partsDot),
          TextSpan(text: text),
        ],
      ),
    );
    final empty = text.isEmpty && status == null;
    // an empty line is a space, so it keeps the height of a full one and the
    // name above it stays put whatever the columns (DECISIONS "Row text")
    if (!withScore && yourScore == null) {
      return empty ? OneLineText('\u00A0', style: style) : words;
    }
    final scores = OneLineText.rich(
      TextSpan(
        style: style,
        children: [
          if (withScore) ...[
            if (!empty) const TextSpan(text: partsDot),
            const WidgetSpan(
              alignment: PlaceholderAlignment.middle,
              child: ScoreTip(
                child: ScoreStar(size: Tokens.text1, color: Tokens.star),
              ),
            ),
            TextSpan(
              text: ' ${formatMalScore(malScore)}',
              style: AppText.tally(Tokens.ink, size: Tokens.text1),
            ),
          ],
          if (yourScore case final score?) ...[
            if (!empty || withScore) const TextSpan(text: partsDot),
            TextSpan(
              text: '$score',
              style: AppText.tally(Tokens.pop, size: Tokens.text1),
            ),
          ],
        ],
      ),
    );
    if (empty) return scores;
    // the words give way, never the scores after them
    return LayoutBuilder(
      builder: (context, room) => Row(
        children: [
          Flexible(child: words),
          ConstrainedBox(
            constraints: BoxConstraints(maxWidth: room.maxWidth),
            child: scores,
          ),
        ],
      ),
    );
  }
}
