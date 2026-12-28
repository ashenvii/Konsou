import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/score_star.dart';
import '../library/row_labels.dart';
import '../library/entry_status.dart';
import 'mal_score_line.dart';
import 'one_line_text.dart';
import 'score_tip.dart';

/// The small line under a row's name: "TV · 2023" (the Library list gives
/// what has no column of its own). Where the MAL column has no room, MAL's
/// score joins it, "TV · ★ 9.29", and then your score in pop, as a card
/// draws it. On a small row the words end in an ellipsis and the scores
/// stay whole. With [last] given, as on a phone, the parts stand in the order
/// they matter, your score before MAL's and [last] at the end, and one with no
/// room is left out whole.
class RowSmallLine extends StatelessWidget {
  const RowSmallLine(
    this.text, {
    super.key,
    this.status,
    this.fresh,
    this.withScore = false,
    this.malScore,
    this.yourScore,
    this.last,
  });

  final String text;

  /// Leads the line in words, green once completed.
  final EntryStatus? status;

  /// What is new for you, in green after [text]: "2 behind".
  final String? fresh;
  final bool withScore;
  final double? malScore;
  final int? yourScore;

  /// What matters least, the line's last part; null for a line in the usual
  /// order.
  final String? last;

  @override
  Widget build(BuildContext context) {
    final style = AppText.caption(Tokens.inkMuted);
    final status = this.status;
    final wordSpans = [
      if (status != null)
        TextSpan(
          text: status.label,
          style: AppText.caption(
            status == EntryStatus.completed ? Tokens.live : Tokens.inkSoft,
          ),
        ),
      if (status != null && text.isNotEmpty) const TextSpan(text: partsDot),
      TextSpan(text: text),
      if (fresh case final fresh?) ...[
        if (status != null || text.isNotEmpty) const TextSpan(text: partsDot),
        TextSpan(text: fresh, style: AppText.caption(Tokens.live)),
      ],
    ];
    final words = OneLineText.rich(TextSpan(style: style, children: wordSpans));
    final empty = text.isEmpty && status == null && fresh == null;
    // an empty line is a space, so it keeps the height of a full one and the
    // name above it stays put whatever the columns (DECISIONS "Row text")
    if (!withScore && yourScore == null && last == null) {
      return empty ? OneLineText('\u00A0', style: style) : words;
    }
    final malSpans = [
      if (withScore) ...[
        WidgetSpan(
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
    ];
    final yourSpans = [
      if (yourScore case final score?)
        TextSpan(
          text: '$score',
          style: AppText.tally(Tokens.pop, size: Tokens.text1),
        ),
    ];
    const dot = TextSpan(text: partsDot);
    if (last case final last?) {
      final parts = [
        if (!empty) wordSpans,
        if (yourSpans.isNotEmpty) yourSpans,
        if (malSpans.isNotEmpty) malSpans,
        if (last.isNotEmpty) [TextSpan(text: last)],
      ];
      // what does not fit goes to a second line, which is cut off whole
      return SizedBox(
        height: MalScoreLine.heightFor(MediaQuery.textScalerOf(context)),
        child: ClipRect(
          clipper: const _OneLine(),
          child: Wrap(
            runSpacing: _OneLine.room * 2,
            children: [
              for (final (index, part) in parts.indexed)
                OneLineText.rich(
                  TextSpan(
                    style: style,
                    children: [if (index > 0) dot, ...part],
                  ),
                ),
            ],
          ),
        ),
      );
    }
    final scores = OneLineText.rich(
      TextSpan(
        style: style,
        children: [
          if (withScore && !empty) dot,
          ...malSpans,
          if (yourScore != null && (!empty || withScore)) dot,
          ...yourSpans,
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

/// The first line whole: letters reach a little out of a line as tall as the
/// type.
class _OneLine extends CustomClipper<Rect> {
  const _OneLine();

  static const double room = Tokens.space1;

  @override
  Rect getClip(Size size) => (Offset.zero & size).inflate(room);

  @override
  bool shouldReclip(_OneLine old) => false;
}
