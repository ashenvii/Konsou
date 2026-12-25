import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../components/score_tip.dart';
import '../../components/skeleton_line.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/missing_info.dart';
import '../../detail/title_details.dart';
import '../../icons/score_star.dart';
import '../../library/count_format.dart';
import '../../library/row_labels.dart';
import 'detail_frame.dart';

/// MyAnimeList's numbers as one band: the score, rank, popularity and the
/// share who finish it, side by side with a line between, each with a few
/// words on what it counts. All four always stand: one that is missing says
/// so in words with the reason under its label, and one on its way is a
/// skeleton. On a phone they go two by two.
class DetailBand extends StatelessWidget {
  const DetailBand({
    super.key,
    required this.details,
    this.load = DetailsLoad.loaded,
  });

  final TitleDetails details;
  final DetailsLoad load;

  @override
  Widget build(BuildContext context) {
    final finished = details.listCounts?.completed ?? 0;
    final scoredBy = details.scoredBy;
    final members = details.listUsers;
    final cells = [
      _Cell(
        details.score == null ? null : formatMalScore(details.score),
        'MAL score',
        note: scoredBy == null
            ? 'from its viewers'
            : 'from ${formatCount(scoredBy)} people',
        missing: explainNoScore(details, load),
        load: load,
        star: true,
      ),
      _Cell(
        details.rank == null ? null : '#${details.rank}',
        'Rank',
        note: 'by score',
        missing: explainNoRank(details, load),
        load: load,
      ),
      _Cell(
        details.popularity == null ? null : '#${details.popularity}',
        'Popularity',
        note: members == null
            ? 'by lists it is on'
            : 'on ${formatCount(members)} lists',
        missing: explainNoPopularity(load),
        load: load,
      ),
      _Cell(
        finished == 0 || (members ?? 0) == 0
            ? null
            : formatShare(finished, members!),
        'Finish it',
        note: 'of those who list it',
        missing: explainNoFinish(details, load),
        load: load,
      ),
    ];
    final pairs =
        DetailFrame.isPhone(context) ||
        DetailFrame.lowHeightOf(context) != null;
    final across = pairs ? 2 : cells.length;
    final rows = [
      for (var i = 0; i < cells.length; i += across)
        cells.sublist(i, i + across),
    ];
    const line = BorderSide(color: Tokens.line);
    final band = Column(
      children: [
        for (final (r, row) in rows.indexed)
          DecoratedBox(
            decoration: BoxDecoration(
              border: r == 0 ? null : const Border(top: line),
            ),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final (i, cell) in row.indexed)
                    Expanded(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          border: i == 0 ? null : const Border(left: line),
                        ),
                        child: cell,
                      ),
                    ),
                ],
              ),
            ),
          ),
      ],
    );
    return ColoredBox(color: Tokens.panelFill, child: band);
  }
}

class _Cell extends StatelessWidget {
  const _Cell(
    this.value,
    this.label, {
    required this.note,
    required this.missing,
    required this.load,
    this.star = false,
  });

  final String? value;
  final String label;

  /// What the number counts, under its label.
  final String note;

  /// What it says with no [value].
  final MissingNumber missing;
  final DetailsLoad load;

  /// MAL's score carries its gold star and number.
  final bool star;

  @override
  Widget build(BuildContext context) {
    final value = this.value;
    final number = AppText.tally(
      star ? Tokens.star : Tokens.ink,
      size: Tokens.text4,
    );
    final waiting = value == null && load == DetailsLoad.loading;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space3,
        vertical: Tokens.space4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (star) ...[
                  const ScoreTip(
                    child: ScoreStar(size: Tokens.text3, color: Tokens.star),
                  ),
                  const SizedBox(width: Tokens.space2),
                ],
                Flexible(child: OneLineText(value, style: number)),
              ],
            )
          else
            Stack(
              alignment: Alignment.center,
              children: [
                // an empty number holds the line, so the labels stay level
                ExcludeSemantics(child: Text('', style: number)),
                if (waiting)
                  Semantics(
                    label: loadingDetails,
                    child: const SizedBox(
                      width: Tokens.space5 * 3,
                      child: SkeletonLine.full(size: Tokens.text3),
                    ),
                  )
                else
                  OneLineText(
                    missing.word,
                    style: AppText.label(
                      Tokens.inkMuted,
                      bold: true,
                      size: Tokens.text3,
                    ),
                  ),
              ],
            ),
          const SizedBox(height: Tokens.space2),
          OneLineText(label, style: AppText.caption(Tokens.inkSoft)),
          if (!waiting) ...[
            const SizedBox(height: Tokens.space1),
            Text(
              value == null ? missing.reason : note,
              textAlign: TextAlign.center,
              style: AppText.caption(Tokens.inkMuted).wrapped,
            ),
          ],
        ],
      ),
    );
  }
}
