import 'package:flutter/widgets.dart';

import '../../app/detail_providers.dart';
import '../../components/held_lines.dart';
import '../../components/mal_score_line.dart';
import '../../components/measure_text.dart';
import '../../components/one_line_text.dart';
import '../../components/skeleton_lines.dart';
import '../../components/skeleton_swap.dart';
import '../../components/status_mark.dart';
import '../../components/tag.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../detail/title_details.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'list_columns.dart';

/// The short preview at the top of a title's quick panel: the name (room for
/// two lines) with your status in a tag beside its first line, or on a line
/// of its own under the name when the name would be cut beside it, one line of type, year, episodes and MAL's score,
/// then two lines of the synopsis. The full synopsis and the rest wait on
/// Detail. The synopsis waits for the full fetch, as skeletons while it runs
/// and as one muted line when it cannot; a title with no MAL page says so in
/// its place.
/// The tag of a title that is not on the list yet.
const notOnListLabel = 'Not on your list';

class CardDetails extends StatelessWidget {
  const CardDetails({
    super.key,
    required this.name,
    required this.status,
    required this.details,
    required this.fetch,
    required this.malScore,
    this.mediaType,
    this.startDate,
    this.episodes,
    this.season,
    this.scorePending = false,
    this.notLinked = false,
  });

  /// The preview of a Library [row], with what its title's page has so far.
  CardDetails.forRow(
    LibraryRow row, {
    Key? key,
    required TitleDetails? details,
    required DetailFetch fetch,
    bool listed = true,
  }) : this(
         key: key,
         name: row.name,
         status: listed ? row.status : null,
         mediaType: row.mediaType,
         startDate: row.startDate,
         episodes: row.episodes,
         season: formatPanelSeason(row),
         details: details,
         fetch: fetch,
         malScore: row.malScore,
         scorePending: row.isScorePending,
         notLinked: row.isNotLinked,
       );

  /// The card's name, until the details give theirs.
  final String name;

  /// Null for a title not on the list.
  final EntryStatus? status;
  final TitleDetails? details;
  final DetailFetch fetch;
  final double? malScore;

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

  static const offlineNote = "Synopsis comes when you're online.";
  static const notLinkedNote = 'Not linked to a MyAnimeList page yet';

  /// Lines of the synopsis the preview keeps.
  static const synopsisLines = 2;

  @override
  Widget build(BuildContext context) {
    final details = this.details;
    final full = details?.isFull ?? false;
    final waiting = !notLinked && !full && fetch == DetailFetch.running;
    final cannot = !notLinked && !full && !waiting;
    final shownName = switch (details?.name) {
      final name? when name.isNotEmpty => name,
      _ => name,
    };
    final count = details?.episodes ?? episodes;
    final meta = joinParts([
      season,
      formatTypeYear(
        details?.mediaType ?? mediaType,
        details?.startDate ?? startDate,
      ),
      if (season == null && count != null && count > 0) formatEpisodes(count),
    ]);
    final caption = AppText.caption(Tokens.inkMuted);
    final heading = AppText.heading.wrapped;
    final textScaler = MediaQuery.textScalerOf(context);
    final status = this.status;
    final tagText = status?.label ?? notOnListLabel;
    final tag = status == null
        ? Tag(tagText, color: Tokens.inkMuted)
        : Tag(
            tagText,
            color: Tokens.ink,
            icon: StatusMark.iconFor(status),
            tinted: true,
          );
    return LayoutBuilder(
      builder: (context, constraints) {
        // beside the name while the whole name still fits there; a long name
        // keeps the width and the tag goes under it
        final beside =
            constraints.maxWidth -
            Tokens.space3 -
            Tag.widthWithIcon(tagText, textScaler);
        final fitsBeside =
            beside > 0 &&
            !measureText(
              shownName,
              heading,
              textScaler: textScaler,
              maxLines: 2,
              maxWidth: beside,
            ).cut;
        // the tag is centred on the name's first line
        final firstLine = measureText(
          ' ',
          heading,
          textScaler: textScaler,
        ).height;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (fitsBeside)
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: HeldLines(shownName, lines: 2, style: heading),
                  ),
                  const SizedBox(width: Tokens.space3),
                  Transform.translate(
                    offset: Offset(
                      0,
                      (firstLine - Tag.heightWithIcon(textScaler)) / 2,
                    ),
                    child: tag,
                  ),
                ],
              )
            else ...[
              HeldLines(shownName, lines: 2, style: heading),
              const SizedBox(height: Tokens.space2),
              tag,
              const SizedBox(height: Tokens.space2),
            ],
            if (fitsBeside) const SizedBox(height: Tokens.space1),
            SizedBox(
              height: MalScoreLine.heightFor(MediaQuery.textScalerOf(context)),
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
            const SizedBox(height: Tokens.space3),
            HeldLines(
              switch ((notLinked, cannot)) {
                (true, _) => notLinkedNote,
                (_, true) => offlineNote,
                _ => details?.synopsis ?? '',
              },
              lines: synopsisLines,
              style: AppText.paragraph(
                notLinked || cannot ? Tokens.inkMuted : Tokens.inkSoft,
              ),
              loading: waiting,
            ),
          ],
        );
      },
    );
  }
}
