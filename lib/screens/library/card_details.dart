import 'package:flutter/widgets.dart';

import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../components/skeleton_swap.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/streamer_mode.dart';
import '../../detail/title_details.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'list_columns.dart';
import 'phone_panel_top.dart';
import '../../components/skeleton_line.dart';

/// The top of a title's quick panel, the title page made small: its [picture]
/// at the right lighting what is beside it, and at the foot the name (two
/// lines at most) over one line of type, year, episodes and MAL's score. A
/// title with no MAL page has no picture and says so in place of the facts.
/// One height whatever it holds, so nothing under it moves. With [phone] it is
/// a [PhonePanelTop] of the same words instead.
class CardDetails extends StatelessWidget {
  const CardDetails(
    this.row, {
    super.key,
    required this.details,
    this.hidden = false,
    this.picture,
    this.phone,
  });

  final LibraryRow row;

  /// What the title's page has so far; the row's own until then.
  final TitleDetails? details;

  /// Whether Streamer mode hides the name, null until that is read.
  final bool? hidden;

  /// The cover and its light, behind the words.
  final Widget? picture;

  /// Set for a phone's panel: what its top has besides.
  final PhonePanelParts? phone;

  static const notLinkedNote = 'Not linked to a MyAnimeList page yet';

  /// How tall it is, and how wide its picture is beside it: it grows with the
  /// text, as the panel's width does.
  static double heightOf(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(Tokens.titlePanelTop);

  @override
  Widget build(BuildContext context) {
    final details = this.details;
    final shownName = formatShownName(switch (details?.name) {
      final name? when name.isNotEmpty => name,
      _ => row.name,
    }, hidden: hidden);
    final season = formatPanelSeason(row);
    final count = details?.episodes ?? row.episodes;
    final meta = row.isNotLinked
        ? notLinkedNote
        : joinParts([
            season,
            formatTypeYear(
              details?.mediaType ?? row.mediaType,
              details?.startDate ?? row.startDate,
            ),
            if (season == null && count != null && count > 0)
              formatEpisodes(count),
          ]);
    // soft, not muted: it lies over the picture's light
    final caption = AppText.caption(Tokens.inkSoft);
    final textScaler = MediaQuery.textScalerOf(context);
    final words = Column(
      mainAxisSize: MainAxisSize.min,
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
              if (!row.isNotLinked) ...[
                if (meta.isNotEmpty) Text(partsDot, style: caption),
                SkeletonSwap(
                  loading: row.isScorePending,
                  // as wide as the score has in a list row
                  skeleton: const SizedBox(
                    width: ListColumns.mal,
                    child: SkeletonLine(size: Tokens.text1),
                  ),
                  child: MalScoreLine(score: row.malScore),
                ),
              ],
            ],
          ),
        ),
      ],
    );
    if (phone case final parts?) {
      return PhonePanelTop(picture: picture, words: words, parts: parts);
    }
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
              child: Align(alignment: Alignment.bottomLeft, child: words),
            ),
          ],
        ),
      ),
    );
  }
}
