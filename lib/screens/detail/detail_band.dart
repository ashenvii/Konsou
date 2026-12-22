import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../components/skeleton_line.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/missing_info.dart';
import '../../detail/title_details.dart';
import '../../icons/score_star.dart';
import '../../library/row_labels.dart';
import 'detail_frame.dart';
import 'tone_light.dart';

/// MyAnimeList's numbers as one band under the top, full width: the score,
/// rank, popularity and the share who finish it, side by side with a line
/// between. All four always stand: one that is missing says so in words with
/// the reason under its label, and one on its way is a skeleton.
/// On a phone width they go two by two. The cover's tone washes its top,
/// carrying the top's light into it.
class DetailBand extends StatelessWidget {
  const DetailBand({
    super.key,
    required this.details,
    this.load = DetailsLoad.loaded,
    this.toneOf,
  });

  final TitleDetails details;
  final DetailsLoad load;

  /// The title whose cover tone washes the band; null for none, as in
  /// Streamer mode on an adult title.
  final int? toneOf;

  @override
  Widget build(BuildContext context) {
    final share = details.completedShare;
    final cells = [
      _Cell(
        details.score == null ? null : formatMalScore(details.score),
        'MAL score',
        missing: explainNoScore(details, load),
        load: load,
        star: true,
      ),
      _Cell(
        details.rank == null ? null : '#${details.rank}',
        'Rank',
        missing: explainNoRank(details, load),
        load: load,
      ),
      _Cell(
        details.popularity == null ? null : '#${details.popularity}',
        'Popularity',
        missing: explainNoPopularity(load),
        load: load,
      ),
      _Cell(
        share == null || share <= 0 ? null : '${(share * 100).round()}%',
        'Finish it',
        missing: explainNoFinish(details, load),
        load: load,
      ),
    ];
    final across = DetailFrame.isPhone(context) ? 2 : cells.length;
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
    final toneOf = this.toneOf;
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Tokens.railFill,
        border: Border(bottom: line),
      ),
      child: toneOf == null
          ? band
          : ToneLight(
              malId: toneOf,
              child: band,
              builder: (context, tone, strength, band) => DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: ToneLight.fade(tone, Tokens.toneWash * strength),
                    stops: [
                      for (final at in ToneLight.stops) at * Tokens.toneWashTo,
                    ],
                  ),
                ),
                child: band,
              ),
            ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(
    this.value,
    this.label, {
    required this.missing,
    required this.load,
    this.star = false,
  });

  final String? value;
  final String label;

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
                  const ScoreStar(size: Tokens.text3, color: Tokens.star),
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
          OneLineText(label, style: AppText.caption(Tokens.inkMuted)),
          if (value == null && !waiting) ...[
            const SizedBox(height: Tokens.space1),
            Text(
              missing.reason,
              textAlign: TextAlign.center,
              style: AppText.caption(Tokens.inkSoft).wrapped,
            ),
          ],
        ],
      ),
    );
  }
}
