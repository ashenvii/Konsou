import 'package:flutter/widgets.dart';

import '../../app/cover_view.dart';
import '../../components/skeleton_swap.dart';
import '../../components/card_foot.dart';
import '../../components/card_name.dart';
import '../../components/cover_image.dart';
import '../../components/faded.dart';
import '../../components/key_cap.dart';
import '../../components/mal_score_line.dart';
import '../../components/one_line_text.dart';
import '../../components/motion.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'row_tap_area.dart';

/// A Library title as a grid card: the cover, the footer under it (status
/// icon, a franchise's season cap, the count), then the name on two lines,
/// with what Display shows: the type in the cover's corner, and the year,
/// MAL's score and your score on a line under the name. Cover, footer and
/// name share one left edge. Hover and keyboard focus ring the cover and lift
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

  /// The height a card of [width] takes: the cover, the footer, the name's
  /// two lines and the facts line, as [display] shows them.
  static double heightFor(
    double width,
    TextScaler textScaler, [
    GridDisplay display = const GridDisplay(),
  ]) =>
      CoverImage.heightFor(width) +
      (display.showsFoot ? Tokens.cardFootHeight : 0) +
      Tokens.space1 +
      CardName.heightFor(textScaler) +
      (display.showsFacts
          ? Tokens.space1 + MalScoreLine.heightFor(textScaler)
          : 0);

  @override
  Widget build(BuildContext context) {
    final loading = row.isLoadingDetails;
    final still = MediaQuery.disableAnimationsOf(context);
    return RowTapArea(
      onOpen: onOpen,
      onContextMenu: onContextMenu,
      builder: (context, state) {
        final lit = held || state.hovered || state.focused;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: lit && !still ? -Tokens.cardLift : 0),
          duration: chooseMotionDuration(context, Tokens.motionQuick),
          curve: Curves.easeOut,
          builder: (context, dy, child) =>
              Transform.translate(offset: Offset(0, dy), child: child),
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
                      ],
                    ),
                  ),
                ),
                if (display.showsFoot)
                  CardFoot(
                    status: showStatus && display.shows(TitleProperty.status)
                        ? row.status
                        : null,
                    count: display.shows(TitleProperty.episodes)
                        ? countLibraryRow(row)
                        : null,
                    season: display.shows(TitleProperty.episodes)
                        ? row.seasonNumber
                        : null,
                  ),
                const SizedBox(height: Tokens.space1),
                CardName(row.name, loading: loading),
                if (display.showsFacts) ...[
                  const SizedBox(height: Tokens.space1),
                  _Facts(row, display: display),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

/// The line under a card's name: the year, MAL's score, your score in pop,
/// each only when Display shows it and the title has it.
class _Facts extends StatelessWidget {
  const _Facts(this.row, {required this.display});

  final LibraryRow row;
  final GridDisplay display;

  @override
  Widget build(BuildContext context) {
    final linked = !row.isNotLinked && !row.isLoadingDetails;
    final score = row.score;
    return SizedBox(
      height: MalScoreLine.heightFor(MediaQuery.textScalerOf(context)),
      child: Row(
        children: [
          if (display.shows(TitleProperty.year) && linked) ...[
            OneLineText(
              formatCardWhen(row.startDate, notAired: row.isNotAired),
              style: AppText.tally(Tokens.inkSoft, size: Tokens.text1),
            ),
            const SizedBox(width: Tokens.space3),
          ],
          if (display.shows(TitleProperty.malScore) && linked) ...[
            // nothing while MAL is asked, then the score fades in
            Flexible(
              child: SkeletonSwap(
                loading: row.isScorePending,
                skeleton: const SizedBox.shrink(),
                child: MalScoreLine(score: row.malScore),
              ),
            ),
            if (!row.isScorePending) const SizedBox(width: Tokens.space3),
          ],
          if (display.shows(TitleProperty.yourScore) && score != null)
            Semantics(
              label: 'Your score $score',
              excludeSemantics: true,
              child: OneLineText(
                '$score',
                style: AppText.led(Tokens.pop, size: Tokens.text1),
              ),
            ),
        ],
      ),
    );
  }
}
