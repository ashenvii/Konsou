import 'package:flutter/widgets.dart';

import '../../components/close_only_guard.dart';
import '../../app/cover_view.dart';
import '../../components/cover_hero.dart';
import '../../components/app_checkbox.dart';
import '../../components/count_display.dart';
import '../../components/mal_score_line.dart';
import '../../components/row_titles.dart';
import '../../components/season_cap.dart';
import '../../components/row_glide.dart';
import '../../components/one_line_text.dart';
import '../../components/skeleton_lines.dart';
import '../../components/status_chip.dart';
import '../../components/skeleton_swap.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'list_columns.dart';
import 'row_tap_area.dart';
import '../../components/skeleton_line.dart';

/// A Library title as a row: the checkbox, the cover, the name over its type,
/// then the columns Display shows (status word, episode display, MAL, Your
/// score, type, year), and the three dots (shown on hover). The
/// header bar over the list names the columns (`LibraryListHeader`), so the
/// row carries no labels of its own.
class LibraryListRow extends StatefulWidget {
  const LibraryListRow({
    super.key,
    required this.row,
    required this.onOpen,
    required this.onCheck,
    required this.onContextMenu,
    required this.menu,
    this.columns = const ListColumns(),
    this.menuShown = false,
    this.showStatus = true,
  });

  final LibraryRow row;

  final VoidCallback onOpen;

  final ValueChanged<bool> onCheck;

  final ValueChanged<Offset> onContextMenu;

  final Widget menu;

  /// The columns Display shows and the row's height.
  final ListColumns columns;

  /// Keeps the three dots showing, as while the quick panel is open.
  final bool menuShown;

  /// Off on a tab of one status, which already names it: no Status column.
  final bool showStatus;

  @override
  State<LibraryListRow> createState() => _LibraryListRowState();
}

class _LibraryListRowState extends State<LibraryListRow> {
  // the pointer is on the checkbox: it takes the hover mark, the row gives it up
  bool _overBox = false;

  @override
  Widget build(BuildContext context) {
    final row = widget.row;
    final columns = widget.columns;
    final completed = row.status == EntryStatus.completed;
    return RowTapArea(
      onOpen: widget.onOpen,
      onContextMenu: widget.onContextMenu,
      builder: (context, state) => LayoutBuilder(
        builder: (context, constraints) {
          final textScaler = MediaQuery.textScalerOf(context);
          final kept = columns.columnsFor(constraints.maxWidth, textScaler);
          bool has(TitleProperty property) => kept.contains(property);
          // shown, but dropped for room
          bool dropped(TitleProperty property) =>
              columns.shows(property) && !has(property);
          return RowGlide(
            on:
                widget.menuShown ||
                ((state.hovered || state.focused) && !_overBox),
            child: Container(
              height: columns.rowHeight,
              // the checkbox's tap zone is the whole left cell, so no left padding
              padding: const EdgeInsets.only(right: Tokens.space3),
              child: Row(
                children: [
                  CloseOnlyGuard(
                    child: AppCheckbox(
                      value: completed ? CheckValue.checked : CheckValue.empty,
                      onChanged: (value) =>
                          widget.onCheck(value == CheckValue.checked),
                      onHover: (over) => setState(() => _overBox = over),
                      zone: Size(Tokens.touchTarget, columns.rowHeight),
                      completes: true,
                    ),
                  ),
                  CoverHero(
                    entryId: row.entryId,
                    child: CoverView(
                      malId: row.malId,
                      width: columns.coverWidth,
                      loading: row.isLoadingDetails,
                    ),
                  ),
                  const SizedBox(width: Tokens.space3),
                  Expanded(
                    child: _Titles(
                      row,
                      // what has no column of its own joins the small line
                      withType: !has(TitleProperty.type),
                      withYear: dropped(TitleProperty.year),
                      withStatus:
                          widget.showStatus && dropped(TitleProperty.status),
                      withEpisodes: dropped(TitleProperty.episodes),
                      withScore: dropped(TitleProperty.malScore),
                      withYourScore: dropped(TitleProperty.yourScore),
                    ),
                  ),
                  ...ListColumns.spaced([
                    if (has(TitleProperty.status) && widget.showStatus)
                      (
                        TitleProperty.status,
                        // at rest at the column's end, so it opens leftward
                        Container(
                          alignment: Alignment.centerRight,
                          padding: EdgeInsets.only(
                            right:
                                ListColumns.widthOf(
                                  TitleProperty.status,
                                  textScaler,
                                ) -
                                ListColumns.centreOf(
                                  TitleProperty.status,
                                  textScaler,
                                ) -
                                Tokens.statusChipHeight / 2,
                          ),
                          child: StatusChip(
                            status: row.status,
                            open:
                                widget.menuShown ||
                                state.hovered ||
                                state.focused,
                          ),
                        ),
                      ),
                    if (has(TitleProperty.episodes))
                      (TitleProperty.episodes, _EpisodeCell(row)),
                    if (has(TitleProperty.malScore))
                      (TitleProperty.malScore, _MalCell(row)),
                    if (has(TitleProperty.yourScore))
                      (
                        TitleProperty.yourScore,
                        Center(
                          child: row.score == null
                              ? null
                              : CountDisplay(total: '${row.score}'),
                        ),
                      ),
                    if (has(TitleProperty.type))
                      (
                        TitleProperty.type,
                        _TextCell(
                          text: switch (row.mediaType) {
                            final type? when type.isNotEmpty => formatType(
                              type,
                            ),
                            _ => '',
                          },
                          style: AppText.label(Tokens.inkSoft),
                        ),
                      ),
                    if (has(TitleProperty.year))
                      (
                        TitleProperty.year,
                        _TextCell(
                          text: row.isNotLinked || row.isLoadingDetails
                              ? ''
                              : formatYear(row.startDate) ?? '?',
                          style: AppText.tally(Tokens.inkSoft),
                        ),
                      ),
                  ], textScaler),
                  const SizedBox(width: Tokens.space2),
                  // the three dots show only while the row is hovered or
                  // focused (always on touch); right click does the same
                  Visibility(
                    visible:
                        widget.menuShown ||
                        state.hovered ||
                        state.focused ||
                        TouchTarget.active,
                    maintainSize: true,
                    maintainAnimation: true,
                    maintainState: true,
                    child: widget.menu,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _TextCell extends StatelessWidget {
  const _TextCell({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) =>
      Center(child: OneLineText(text, style: style));
}

class _Titles extends StatelessWidget {
  const _Titles(
    this.row, {
    required this.withType,
    required this.withYear,
    required this.withStatus,
    required this.withEpisodes,
    required this.withScore,
    required this.withYourScore,
  });

  final LibraryRow row;
  final bool withType;
  final bool withYear;
  final bool withStatus;
  final bool withEpisodes;
  final bool withScore;
  final bool withYourScore;

  @override
  Widget build(BuildContext context) {
    return SkeletonSwap(
      loading: row.isLoadingDetails,
      skeleton: Semantics(label: loadingDetails, child: const SkeletonLines()),
      child: _named(),
    );
  }

  Widget _named() {
    return RowTitles(
      name: row.name,
      line: row.isNotLinked
          ? 'Not linked'
          : joinParts([
              if (row.mediaType case final type?
                  when withType && type.isNotEmpty)
                formatType(type),
              if (withYear) formatYear(row.startDate),
              if (withStatus) row.status.label,
              if (withEpisodes)
                formatProgress(row.episodesWatched, row.episodes),
            ]),
      withScore: withScore && !row.isNotLinked && !row.isScorePending,
      malScore: row.malScore,
      yourScore: withYourScore ? row.score : null,
    );
  }
}

/// The count with its slashes in the column's one place, filled by how much
/// is watched as a grid card's is, and a franchise's season cap hung in the
/// slot in front of it.
class _EpisodeCell extends StatelessWidget {
  const _EpisodeCell(this.row);

  final LibraryRow row;

  @override
  Widget build(BuildContext context) {
    final season = row.seasonNumber;
    return Row(
      children: [
        SizedBox(
          width: ListColumns.seasonSlot,
          child: season == null
              ? null
              : Align(
                  alignment: Alignment.centerRight,
                  child: Padding(
                    padding: const EdgeInsets.only(right: Tokens.space2),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: SeasonCap(season),
                    ),
                  ),
                ),
        ),
        // centred under its caption
        Expanded(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: CountDisplay.of(
              countLibraryRow(row),
              digits: ListColumns.countDigits,
              progress: getWatchedShare(row),
            ),
          ),
        ),
      ],
    );
  }
}

/// MAL's score with the gold star, "?" where MAL has none; a skeleton while
/// the details load, empty for a title with no MAL page.
class _MalCell extends StatelessWidget {
  const _MalCell(this.row);

  final LibraryRow row;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SkeletonSwap(
        loading: row.isLoadingDetails || row.isScorePending,
        // as wide as the score it stands for, centred like it
        skeleton: const SizedBox(width: ListColumns.mal, child: SkeletonLine()),
        child: row.isNotLinked
            ? const SizedBox.shrink()
            : MalScoreLine(score: row.malScore, size: Tokens.text2),
      ),
    );
  }
}
