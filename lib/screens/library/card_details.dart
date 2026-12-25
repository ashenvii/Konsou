import 'package:flutter/widgets.dart';

import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../components/phone_window.dart';
import '../../components/skeleton_swap.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/streamer_mode.dart';
import '../../detail/title_details.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'list_columns.dart';
import '../../components/skeleton_line.dart';

/// The top of a title's quick panel, the title page made small: its [picture]
/// at the right lighting what is beside it, and at the foot the name (two
/// lines at most) over one line of type, year, episodes and MAL's score. A
/// title with no MAL page has no picture and says so in place of the facts.
/// One height whatever it holds, so nothing under it moves.
class CardDetails extends StatelessWidget {
  const CardDetails({
    super.key,
    required this.name,
    required this.details,
    required this.malScore,
    this.hidden = false,
    this.picture,
    this.mediaType,
    this.startDate,
    this.episodes,
    this.season,
    this.scorePending = false,
    this.notLinked = false,
  });

  /// The top for a Library [row], with what its title's page has so far.
  CardDetails.forRow(
    LibraryRow row, {
    Key? key,
    required TitleDetails? details,
    bool? hidden = false,
    Widget? picture,
  }) : this(
         key: key,
         name: row.name,
         hidden: hidden,
         mediaType: row.mediaType,
         startDate: row.startDate,
         episodes: row.episodes,
         season: formatPanelSeason(row),
         details: details,
         malScore: row.malScore,
         scorePending: row.isScorePending,
         notLinked: row.isNotLinked,
         picture: picture,
       );

  /// The card's name, until the details give theirs.
  final String name;

  /// Whether Streamer mode hides the name, null until that is read.
  final bool? hidden;
  final TitleDetails? details;
  final double? malScore;

  /// The cover and its light, behind the words.
  final Widget? picture;

  /// The saved type, start and episode count, until the details give theirs.
  final String? mediaType;
  final String? startDate;
  final int? episodes;

  /// Where a franchise is, such as "Season 2 of 3"; null for one title.
  final String? season;

  /// Details saved, but MAL's score not asked for yet: a skeleton, not "?".
  final bool scorePending;

  /// No MAL page found for the title yet.
  final bool notLinked;

  static const notLinkedNote = 'Not linked to a MyAnimeList page yet';

  /// How tall it is: it grows with the text, as the panel's width does, and
  /// is low on a phone held on its side, so the keys under it show.
  static double heightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(
        isPhoneOnSide(context) ? Tokens.titlePanelTopLow : Tokens.titlePanelTop,
      );

  @override
  Widget build(BuildContext context) {
    final details = this.details;
    final shownName = formatShownName(switch (details?.name) {
      final name? when name.isNotEmpty => name,
      _ => name,
    }, hidden: hidden);
    final count = details?.episodes ?? episodes;
    final meta = notLinked
        ? notLinkedNote
        : joinParts([
            season,
            formatTypeYear(
              details?.mediaType ?? mediaType,
              details?.startDate ?? startDate,
            ),
            if (season == null && count != null && count > 0)
              formatEpisodes(count),
          ]);
    // soft, not muted: it lies over the picture's light
    final caption = AppText.caption(Tokens.inkSoft);
    final textScaler = MediaQuery.textScalerOf(context);
    return SizedBox(
      height: heightOf(context),
      child: ColoredBox(
        color: Tokens.ground,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ?picture,
            Padding(
              padding: const EdgeInsets.fromLTRB(
                Tokens.space4,
                Tokens.space4,
                Tokens.space4,
                Tokens.space3,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // names the quick panel it is on, for a screen reader
                  Semantics(
                    container: true,
                    namesRoute: true,
                    child: Text(
                      shownName,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.heading.wrapped,
                    ),
                  ),
                  const SizedBox(height: Tokens.space1),
                  SizedBox(
                    height: MalScoreLine.heightFor(textScaler),
                    child: Row(
                      children: [
                        Flexible(child: OneLineText(meta, style: caption)),
                        if (!notLinked) ...[
                          if (meta.isNotEmpty) Text(partsDot, style: caption),
                          SkeletonSwap(
                            loading: scorePending,
                            // as wide as the score has in a list row
                            skeleton: const SizedBox(
                              width: ListColumns.mal,
                              child: SkeletonLine(size: Tokens.text1),
                            ),
                            child: MalScoreLine(score: malScore),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
