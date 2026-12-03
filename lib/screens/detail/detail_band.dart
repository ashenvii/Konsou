import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/title_details.dart';
import '../../icons/score_star.dart';
import '../../library/row_labels.dart';

/// MyAnimeList's numbers as one band under the top, full width: the score,
/// rank, popularity and the share who finish it, side by side with a line
/// between. A number it has none of is left out. With none it draws nothing.
class DetailBand extends StatelessWidget {
  const DetailBand({super.key, required this.details});

  final TitleDetails details;

  static bool hasAny(TitleDetails details) =>
      details.score != null ||
      details.rank != null ||
      details.popularity != null ||
      (details.completedShare ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    if (!hasAny(details)) return const SizedBox.shrink();
    final share = details.completedShare;
    final cells = [
      if (details.score != null)
        _Cell(formatMalScore(details.score), 'MAL score', star: true),
      if (details.rank != null) _Cell('#${details.rank}', 'Rank'),
      if (details.popularity != null)
        _Cell('#${details.popularity}', 'Popularity'),
      if (share != null && share > 0)
        _Cell('${(share * 100).round()}%', 'Finish it'),
    ];
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: Tokens.railFill,
        border: Border(bottom: BorderSide(color: Tokens.line)),
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final (i, cell) in cells.indexed)
              Expanded(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: i == 0
                        ? null
                        : const Border(left: BorderSide(color: Tokens.line)),
                  ),
                  child: cell,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.value, this.label, {this.star = false});

  final String value;
  final String label;

  /// MAL's score carries its gold star and number.
  final bool star;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space3,
        vertical: Tokens.space4,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (star) ...[
                const ScoreStar(size: Tokens.text3, color: Tokens.star),
                const SizedBox(width: Tokens.space2),
              ],
              Flexible(
                child: OneLineText(
                  value,
                  style: AppText.tally(
                    star ? Tokens.star : Tokens.ink,
                    size: Tokens.text4,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: Tokens.space2),
          OneLineText(label, style: AppText.caption(Tokens.inkMuted)),
        ],
      ),
    );
  }
}
