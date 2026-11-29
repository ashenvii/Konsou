import '../../components/measure_text.dart';

import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/episode_column.dart';
import '../../components/one_line_text.dart';
import '../../components/pressable.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';

/// The Library list's columns, shared by its header bar and its rows so the
/// two always line up: the ones Display shows, at the row height it picked.
/// A row that would leave the name less than a grid card's width drops every
/// column but Episodes; the status and MAL's score join the small line under
/// the name instead.
class ListColumns {
  const ListColumns([this.display = const ListDisplay()]);

  final ListDisplay display;

  bool shows(TitleProperty property) => display.shows(property);

  double get rowHeight => switch (display.rowHeight) {
    RowHeight.short => Tokens.listRowShort,
    RowHeight.medium => Tokens.listRowHeight,
    RowHeight.tall => Tokens.listRowTall,
  };

  /// A row's cover: a little shorter than the row, two thirds as wide as tall.
  double get coverWidth =>
      ((rowHeight - Tokens.space3) * 2 / 3).roundToDouble();

  /// The checkbox's cell, the cover and the gap after it.
  double get lead => Tokens.touchTarget + coverWidth + Tokens.space3;

  /// The status icon and the longest status word, "Not interested".
  static const status = Tokens.space5 * 5;

  /// The season cap's slot, then a count display of four places a side.
  static const episodes = EpisodeColumn.width;

  /// In front of the count, room for a franchise's season cap ("S2"), so the
  /// counts down the column keep one place whether a row has a cap or not.
  static const seasonSlot = Tokens.space5 + Tokens.space3;

  /// The places each number of the count takes, so the slashes line up.
  static const countDigits = 4;
  static const mal = Tokens.space5 * 2 + Tokens.space4;

  /// The longest type word, "TV Special".
  static const type = Tokens.space5 * 3 + Tokens.space2;

  /// Four digits, or "?".
  static const year = Tokens.space5 * 3;

  /// The menu key at the row's end and the gaps around it.
  static const trail = Tokens.space2 + Tokens.controlHeight + Tokens.space3;

  /// What a wide row takes beside the name at this text size. The status
  /// column counts on every tab, so all tabs go narrow at one width.
  double besideName(TextScaler textScaler) =>
      lead +
      Tokens.space3 +
      (shows(TitleProperty.status) ? status : 0) +
      (shows(TitleProperty.episodes) ? episodes : 0) +
      (shows(TitleProperty.malScore) ? mal : 0) +
      (shows(TitleProperty.yourScore) ? yourScore(textScaler) : 0) +
      (shows(TitleProperty.type) ? type : 0) +
      (shows(TitleProperty.year) ? year : 0) +
      trail;

  bool isNarrow(double rowWidth, TextScaler textScaler) =>
      rowWidth - besideName(textScaler) < Tokens.gridCardMinWidth;

  /// Whether [property] has its own column in a row this wide.
  bool hasColumn(TitleProperty property, {required bool narrow}) =>
      shows(property) && (property == TitleProperty.episodes || !narrow);

  static TextStyle captionStyle(Color color) =>
      AppText.label(color, bold: true, size: Tokens.text1);

  static const yourScoreLabel = 'Your score';

  /// As wide as its caption at the current text size, and never narrower
  /// than a two-digit well.
  static double yourScore(TextScaler textScaler) {
    final width = measureText(
      yourScoreLabel,
      captionStyle(Tokens.ink),
      textScaler: textScaler,
    ).width.ceilToDouble();
    return max(width + Tokens.space2, Tokens.space5 * 2);
  }
}

/// The bar over the Library list that names its columns, a hairline under
/// it and no fill of its own: the page's top gives it one once scrolled
/// (`LibraryTop`), and puts the folded title in its [lead]. Name, Episodes, MAL
/// and Your score sort the list on a click (first order, flipped, off back to
/// Recent); [shown] is the Library's sort, marked when it is one of them.
class LibraryListHeader extends StatelessWidget {
  const LibraryListHeader({
    super.key,
    required this.shown,
    required this.onPick,
    this.columns = const ListColumns(),
    this.endInset = 0,
    this.lead,
    this.showStatus = true,
  });

  final ListColumns columns;

  /// Off on a tab of one status: no Status column.
  final bool showStatus;

  /// Over the checkbox and cover: the folded title once the page scrolls.
  final Widget? lead;

  final LibrarySort shown;
  final ValueChanged<SortBy> onPick;

  /// Room the rows leave at their right, such as Name's letter strip.
  final double endInset;

  @override
  Widget build(BuildContext context) {
    Widget caption(
      SortBy column,
      String label, {
      double? width,
      bool centred = false,
    }) {
      final cell = _Caption(
        label: label,
        centred: centred,
        sorted: shown.by == column ? shown : null,
        onPressed: () => onPick(column),
      );
      return width == null
          ? Expanded(child: cell)
          : SizedBox(width: width, child: cell);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScaler = MediaQuery.textScalerOf(context);
        final narrow = columns.isNarrow(
          constraints.maxWidth - endInset,
          textScaler,
        );
        bool has(TitleProperty property) =>
            columns.hasColumn(property, narrow: narrow);
        return Container(
          height: Tokens.controlHeight,
          padding: EdgeInsets.only(right: endInset),
          decoration: const BoxDecoration(
            border: Border(bottom: BorderSide(color: Tokens.line)),
          ),
          child: Row(
            children: [
              SizedBox(width: columns.lead, child: lead),
              caption(SortBy.name, 'Anime name'),
              const SizedBox(width: Tokens.space3),
              if (has(TitleProperty.status) && showStatus)
                // drawn as a caption, but status is not a sort
                const _Plain('Status', width: ListColumns.status),
              if (has(TitleProperty.episodes)) ...[
                // over the counts, past the season caps' slot
                const SizedBox(width: ListColumns.seasonSlot),
                caption(
                  SortBy.episodes,
                  'Episodes',
                  width: ListColumns.episodes - ListColumns.seasonSlot,
                ),
              ],
              if (has(TitleProperty.malScore))
                caption(SortBy.malScore, 'MAL', width: ListColumns.mal),
              if (has(TitleProperty.yourScore))
                caption(
                  SortBy.yourScore,
                  ListColumns.yourScoreLabel,
                  width: ListColumns.yourScore(textScaler),
                  centred: true,
                ),
              if (has(TitleProperty.type))
                const _Plain('Type', width: ListColumns.type),
              if (has(TitleProperty.year))
                const _Plain('Year', width: ListColumns.year),
              const SizedBox(width: ListColumns.trail),
            ],
          ),
        );
      },
    );
  }
}

class _Plain extends StatelessWidget {
  const _Plain(this.label, {required this.width});

  final String label;
  final double width;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    child: _Caption(label: label, sorted: null, onPressed: null),
  );
}

class _Caption extends StatelessWidget {
  const _Caption({
    required this.label,
    required this.sorted,
    required this.onPressed,
    this.centred = false,
  });

  final String label;

  /// Over a column whose values are centred, as Your score's are.
  final bool centred;
  final LibrarySort? sorted;

  /// Null for a column that does not sort.
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final sorted = this.sorted;
    final how = sorted == null
        ? 'not sorted'
        : sorted.descending
        ? 'sorted descending'
        : 'sorted ascending';
    return Pressable(
      label: onPressed == null ? label : '$label, $how',
      onPressed: onPressed,
      builder: (context, state) {
        final lit = state.hovered || state.focused;
        final color = sorted != null
            ? Tokens.ink
            : lit
            ? Tokens.inkSoft
            : Tokens.inkMuted;
        return Align(
          alignment: centred ? Alignment.center : Alignment.centerLeft,
          child: Container(
            height: Tokens.controlHeight,
            decoration: BoxDecoration(
              border: Border(
                bottom: BorderSide(
                  color: sorted != null
                      ? Tokens.pop
                      : Tokens.ground.withValues(alpha: 0),
                  width: Tokens.litEdge,
                ),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: OneLineText(
                    label,
                    style: ListColumns.captionStyle(color),
                  ),
                ),
                if (sorted != null) ...[
                  const SizedBox(width: Tokens.space1),
                  RotatedBox(
                    quarterTurns: sorted.descending ? 0 : 2,
                    child: const AppIcon(
                      AppIcons.chevronDown,
                      size: Tokens.text1,
                      color: Tokens.pop,
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
