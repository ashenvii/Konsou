import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../components/cover_hero.dart';
import '../../components/skeleton_swap.dart';
import '../../components/spring_to.dart';
import '../../components/card_foot.dart';
import '../../components/status_mark.dart';
import '../../library/entry_status.dart';
import '../../components/card_name.dart';
import '../../components/cover_image.dart';
import '../../components/faded.dart';
import '../../components/key_cap.dart';
import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'row_tap_area.dart';

/// A Library title as a grid card: the cover, one row under it, then the name
/// on two lines, with what Display shows. On the cover the type sits at the
/// top left, and the status over your score in one stack at the top right.
/// The row holds the year and MAL's score at the left, a franchise's season
/// cap and the count with its progress fill at the right; the count spans
/// the row when the facts are off, and with all three off there is no row.
/// Cover, row and name share one left edge. Hover and keyboard focus ring the cover and lift
/// the card. Right click (a long press on touch) opens the
/// title's quick panel.
class LibraryGridCard extends StatelessWidget {
  const LibraryGridCard({
    super.key,
    required this.row,
    required this.onOpen,
    this.showStatus = true,
    required this.onContextMenu,
    this.faded = false,
    this.held = false,
    this.display = const GridDisplay(),
  });

  /// What the card shows besides its cover and name.
  final GridDisplay display;

  /// The cover is grey, as while another card's quick panel is open.
  final bool faded;

  /// Ringed as if hovered, as the card whose quick panel is open.
  final bool held;

  final LibraryRow row;

  /// Off on a tab of one status, which already names it.
  final bool showStatus;

  final VoidCallback onOpen;

  final ValueChanged<Offset> onContextMenu;

  /// The height a card of [width] takes: the cover, the row under it when
  /// [display] shows one, and the name's two lines.
  static double heightFor(
    double width,
    TextScaler textScaler, [
    GridDisplay display = const GridDisplay(),
  ]) =>
      CoverImage.heightFor(width) +
      (display.showsFoot ? Tokens.cardFootHeight : 0) +
      Tokens.space1 +
      CardName.heightFor(textScaler);

  /// The status over your score at the cover's top right, or null when
  /// neither shows.
  Widget? _corner(LibraryRow row) {
    final status = showStatus && display.shows(TitleProperty.status)
        ? row.status
        : null;
    final score = display.shows(TitleProperty.yourScore) ? row.score : null;
    if (status == null && score == null) return null;
    return _CornerStack(status: status, score: score);
  }

  /// The row under the cover: the year and MAL's score at the left, the
  /// season cap and the count at the right.
  Widget _foot() {
    final linked = !row.isNotLinked && !row.isLoadingDetails;
    final episodes = display.shows(TitleProperty.episodes);
    return CardFoot(
      stretch: true,
      countSize: Tokens.text1,
      count: episodes ? countLibraryRow(row) : null,
      season: episodes ? row.seasonNumber : null,
      progress: watchedShare(row),
      facts: [
        if (display.shows(TitleProperty.year) && linked)
          OneLineText(
            formatCardWhen(row.startDate, notAired: row.isNotAired),
            style: AppText.tally(Tokens.inkSoft, size: Tokens.text1),
          ),
        // nothing while MAL is asked, then the score fades in
        if (display.shows(TitleProperty.malScore) && linked)
          SkeletonSwap(
            loading: row.isScorePending,
            skeleton: const SizedBox.shrink(),
            child: MalScoreLine(score: row.malScore),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final loading = row.isLoadingDetails;
    final still = MediaQuery.disableAnimationsOf(context);
    return RowTapArea(
      onOpen: onOpen,
      onContextMenu: onContextMenu,
      builder: (context, state) {
        final lit = held || state.hovered || state.focused;
        // the lift and the press are springs: a pointer that leaves mid lift,
        // or a press let go halfway, turns back from where the card is
        return SpringTo(
          value: lit && !still ? -Tokens.cardLift : 0,
          builder: (context, dy, child) =>
              Transform.translate(offset: Offset(0, dy), child: child),
          child: SpringTo(
            value: state.pressed ? Tokens.cardPressScale : 1,
            response: Tokens.springPressResponse,
            builder: (context, scale, child) =>
                Transform.scale(scale: scale, child: child),
            child: LayoutBuilder(
              builder: (context, constraints) => Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DecoratedBox(
                    position: DecorationPosition.foreground,
                    decoration: BoxDecoration(
                      borderRadius: Tokens.coverCorners,
                      border: Border.all(
                        color: Tokens.pop.withValues(alpha: lit ? 1 : 0),
                        width: Tokens.hoverEdge,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: Tokens.coverCorners,
                      // the cover and its caps fly to the title's page
                      child: CoverHero(
                        entryId: row.entryId,
                        child: Stack(
                          children: [
                            Faded(
                              on: faded,
                              child: CoverView(
                                malId: row.malId,
                                width: constraints.maxWidth,
                                loading: loading,
                              ),
                            ),
                            if (display.shows(TitleProperty.type))
                              if (row.mediaType case final type?
                                  when type.isNotEmpty)
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  child: KeyCaps(formatType(type)),
                                ),
                            if (_corner(row) case final corner?)
                              Positioned(right: 0, top: 0, child: corner),
                          ],
                        ),
                      ),
                    ),
                  ),
                  if (display.showsFoot) _foot(),
                  const SizedBox(height: Tokens.space1),
                  CardName(row.name, loading: loading),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// The cover's top right stack: the status over your score, each cap one
/// width, whichever of them shows.
class _CornerStack extends StatelessWidget {
  const _CornerStack({this.status, this.score});

  final EntryStatus? status;
  final int? score;

  Widget _face(Widget child) => Container(
    width: Tokens.coverCapWidth,
    color: Tokens.keyCapFace,
    padding: const EdgeInsets.symmetric(vertical: Tokens.keyPadY),
    alignment: Alignment.center,
    child: child,
  );

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final score = this.score;
    // the slab under the faces is the key's side, as on the type's cap
    return ColoredBox(
      color: Tokens.keyCapSlab,
      child: Padding(
        padding: const EdgeInsets.only(bottom: Tokens.keyDepth),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (status != null)
              _face(
                Semantics(
                  label: status.label,
                  excludeSemantics: true,
                  child: StatusMark(
                    status,
                    color: Tokens.inkSoft,
                    size: Tokens.text2,
                  ),
                ),
              ),
            if (status != null && score != null) const SizedBox(height: 1),
            if (score != null)
              _face(
                Semantics(
                  label: 'Your score $score',
                  excludeSemantics: true,
                  child: Text(
                    '$score',
                    maxLines: 1,
                    style: AppText.led(Tokens.pop, size: Tokens.text1),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
