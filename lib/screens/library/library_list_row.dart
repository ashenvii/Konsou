import 'package:flutter/widgets.dart';

import '../../components/close_only_guard.dart';
import '../../app/cover_view.dart';
import '../../components/cover_hero.dart';
import '../../components/app_checkbox.dart';
import '../../components/mal_score_line.dart';
import '../../components/row_titles.dart';
import '../../components/row_glide.dart';
import '../../components/skeleton_lines.dart';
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
import 'title_progress.dart';
import '../../components/skeleton_line.dart';

/// A Library title as a row: the checkbox, the cover, the name over its
/// status, type and year, then a column for each number Display shows
/// (episodes, MAL, Your score), and the three dots (shown on hover). The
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

  /// Off on a tab of one status, which already names it: it says no status.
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
          final spare = columns.spareFor(
            constraints.maxWidth,
            textScaler,
            kept,
          );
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
                      withType: columns.shows(TitleProperty.type),
                      withYear: columns.shows(TitleProperty.year),
                      withStatus:
                          widget.showStatus &&
                          columns.shows(TitleProperty.status),
                      withEpisodes: dropped(TitleProperty.episodes),
                      withScore: dropped(TitleProperty.malScore),
                      withYourScore: dropped(TitleProperty.yourScore),
                    ),
                  ),
                  ...ListColumns.spaced(
                    [
                      if (has(TitleProperty.episodes))
                        (TitleProperty.episodes, TitleProgress(row)),
                      if (has(TitleProperty.malScore))
                        (TitleProperty.malScore, _MalCell(row)),
                      if (has(TitleProperty.yourScore))
                        (
                          TitleProperty.yourScore,
                          Center(
                            // one digit stands under the last of two
                            child: row.score == null
                                ? null
                                : Text(
                                    '${row.score}'.padLeft(2),
                                    semanticsLabel: '${row.score}',
                                    style: AppText.tally(Tokens.pop),
                                  ),
                          ),
                        ),
                    ],
                    textScaler,
                    spare: spare,
                  ),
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
    final count = countLibraryRow(row);
    return RowTitles(
      name: row.name,
      line: row.isNotLinked
          ? 'Not linked'
          : joinParts([
              // first, so a narrow line cuts the type before the count
              if (withEpisodes) '${count.done} / ${count.total}',
              if (row.mediaType case final type?
                  when withType && type.isNotEmpty)
                formatType(type),
              if (withYear) formatYear(row.startDate),
            ]),
      status: withStatus ? row.status : null,
      withScore: withScore && !row.isNotLinked && !row.isScorePending,
      malScore: row.malScore,
      yourScore: withYourScore ? row.score : null,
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
