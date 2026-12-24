import 'package:flutter/widgets.dart';

import '../../components/cap_centered.dart';
import '../../components/cap_centered_text.dart';
import '../../components/score_tip.dart';
import '../../components/tag.dart';
import '../../components/tipped_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/info_labels.dart';
import '../../detail/title_details.dart';
import '../../icons/score_star.dart';
import '../../library/row_labels.dart';
import 'detail_frame.dart';

/// The title, the one big line of the page, its [otherNames] on one soft line
/// under it, then what most people look for first, from [details]: MAL's
/// score, the rank of a title in the first thousand, what it is, when, how
/// long and who made it, and its genres as tags. A [tag] stands over it all
/// when there is one (the airing tag). On a phone the title is smaller, and
/// upright all are centred.
class DetailHeader extends StatelessWidget {
  const DetailHeader({
    super.key,
    required this.name,
    this.otherNames,
    this.details,
    this.tag,
  });

  final String name;
  final String? otherNames;
  final TitleDetails? details;
  final Widget? tag;

  // the see-through fill of the keys under them
  static final _tagFill = Tokens.ink.withValues(alpha: Tokens.faceAlpha);

  // a rank past this says little, so it waits in the numbers further down
  static const _lastRank = 1000;

  @override
  Widget build(BuildContext context) {
    final phone = DetailFrame.isPhone(context);
    final onSide = DetailFrame.lowHeightOf(context) != null;
    final small = phone || onSide;
    final gap = SizedBox(height: onSide ? Tokens.space3 : Tokens.space4);
    final details = this.details;
    final genres = details?.genres ?? const [];
    final facts = details == null ? const <Widget>[] : _facts(details);
    return Column(
      crossAxisAlignment: phone
          ? CrossAxisAlignment.center
          : CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (tag != null) ...[tag!, const SizedBox(height: Tokens.space3)],
        Text(
          name,
          maxLines: small ? 2 : 3,
          overflow: TextOverflow.ellipsis,
          textAlign: phone ? TextAlign.center : null,
          style: AppText.label(
            Tokens.ink,
            bold: true,
            size: small ? Tokens.text4 : Tokens.text6,
          ).copyWith(height: Tokens.lineHeightTitle),
        ),
        if (otherNames != null) ...[
          SizedBox(height: small ? Tokens.space2 : Tokens.space3),
          TippedText(otherNames!, style: AppText.label(Tokens.inkSoft)),
        ],
        if (facts.isNotEmpty) ...[
          gap,
          Wrap(
            alignment: phone ? WrapAlignment.center : WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Tokens.space4 + Tokens.space1,
            runSpacing: Tokens.space2,
            children: facts,
          ),
        ],
        if (genres.isNotEmpty) ...[
          gap,
          Wrap(
            alignment: phone ? WrapAlignment.center : WrapAlignment.start,
            spacing: Tokens.space2,
            runSpacing: Tokens.space2,
            children: [for (final genre in genres) Tag(genre, fill: _tagFill)],
          ),
        ],
      ],
    );
  }

  static List<Widget> _facts(TitleDetails details) {
    final number = AppText.tally(Tokens.ink);
    final words = AppText.label(Tokens.inkSoft);
    final rank = details.rank;
    return [
      if (details.score != null)
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const ScoreTip(
              child: ScoreStar(size: Tokens.iconSize, color: Tokens.star),
            ),
            const SizedBox(width: Tokens.space2),
            CapCenteredText(formatMalScore(details.score), style: number),
          ],
        ),
      if (rank != null && rank <= _lastRank)
        CapCenteredText('#$rank', style: number),
      for (final fact in listTopFacts(details))
        CapCentered(
          style: words,
          child: TippedText(fact, style: words),
        ),
    ];
  }
}
