import '../../components/measure_text.dart';

import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/episode_column.dart';
import '../../components/one_line_text.dart';
import '../../components/pressable.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';
import 'caption_funnel.dart';
import 'library_sort_key.dart';

/// The Library list's columns, shared by its header bar and its rows so the
/// two always line up: the ones Display shows, at the row height it picked.
/// A row that would leave the name less than a grid card's width drops its
/// columns one at a time, in [dropOrder], until the name has that room; each
/// one dropped joins the small line under the name.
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

  /// The order a row drops its columns in as it narrows.
  static const dropOrder = [
    TitleProperty.year,
    TitleProperty.type,
    TitleProperty.status,
    TitleProperty.malScore,
    TitleProperty.yourScore,
    TitleProperty.episodes,
  ];

  /// How wide [property]'s column is at this text size.
  static double widthOf(TitleProperty property, TextScaler textScaler) =>
      switch (property) {
        TitleProperty.status => status,
        TitleProperty.episodes => episodes,
        TitleProperty.malScore => mal,
        TitleProperty.yourScore => yourScore(textScaler),
        TitleProperty.type => type,
        TitleProperty.year => year,
      };

  /// What a row takes beside the name at this text size with [columns], every
  /// shown one by default. The status column counts on every tab, so all tabs
  /// drop their columns at one width.
  double besideName(TextScaler textScaler, {Set<TitleProperty>? columns}) {
    var width = lead + Tokens.space3 + trail;
    for (final property in columns ?? display.shown) {
      width += widthOf(property, textScaler);
    }
    return width;
  }

  /// The shown properties that have a column of their own in a row
  /// [rowWidth] wide: all of them while the name keeps a grid card's width,
  /// else what is left once [dropOrder] has taken enough.
  Set<TitleProperty> columnsFor(double rowWidth, TextScaler textScaler) {
    final kept = {...display.shown};
    for (final property in dropOrder) {
      if (rowWidth - besideName(textScaler, columns: kept) >=
          Tokens.gridCardMinWidth) {
        break;
      }
      kept.remove(property);
    }
    return kept;
  }

  static TextStyle captionStyle(Color color) =>
      AppText.label(color, bold: true, size: Tokens.text1);

  static const yourScoreLabel = 'Your score';

  /// As wide as its caption and its funnel at the current text size, and
  /// never narrower than a two-digit well.
  static double yourScore(TextScaler textScaler) {
    final width = measureText(
      yourScoreLabel,
      captionStyle(Tokens.ink),
      textScaler: textScaler,
    ).width.ceilToDouble();
    return max(width + captionFunnelRoom + Tokens.space2, Tokens.space5 * 2);
  }
}

/// The bar over the Library list that names its columns, a hairline under
/// it and no fill of its own: the page's top gives it one once scrolled
/// (`LibraryTop`), and puts the folded title in its [lead]. Name, Episodes, MAL
/// and Your score sort the list on a click (first order, flipped, off back to
/// Recent); [shown] is the Library's sort, marked when it is one of them.
/// A column with a filter has its [funnel] beside its caption.
class LibraryListHeader extends StatefulWidget {
  const LibraryListHeader({
    super.key,
    required this.shown,
    required this.onPick,
    this.columns = const ListColumns(),
    this.endInset = 0,
    this.lead,
    this.showStatus = true,
    this.funnel,
  });

  /// The funnel beside [property]'s caption, told whether the pointer is
  /// over the captions; null for none.
  final Widget? Function(TitleProperty property, {required bool shown})? funnel;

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
  State<LibraryListHeader> createState() => _LibraryListHeaderState();
}

class _LibraryListHeaderState extends State<LibraryListHeader> {
  // the pointer is over the captions, so their funnels show
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final columns = widget.columns;
    final shown = widget.shown;
    final onPick = widget.onPick;
    final endInset = widget.endInset;
    final showStatus = widget.showStatus;
    final lead = widget.lead;

    // the caption, and its column's funnel at its right when it has one
    Widget withFunnel(TitleProperty? property, Widget cell) {
      final funnel = property == null
          ? null
          : widget.funnel?.call(property, shown: _hovered);
      if (funnel == null) return cell;
      return Row(
        children: [
          Expanded(child: cell),
          funnel,
        ],
      );
    }

    Widget caption(
      SortBy column,
      String label, {
      double? width,
      bool centred = false,
      TitleProperty? property,
    }) {
      final cell = withFunnel(
        property,
        _Caption(
          label: label,
          centred: centred,
          sorted: shown.by == column ? shown : null,
          onPressed: () => onPick(column),
        ),
      );
      return width == null
          ? Expanded(child: cell)
          : SizedBox(width: width, child: cell);
    }

    Widget plain(String label, double width, TitleProperty property) =>
        SizedBox(
          width: width,
          child: withFunnel(
            property,
            _Caption(label: label, sorted: null, onPressed: null),
          ),
        );

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScaler = MediaQuery.textScalerOf(context);
        final kept = columns.columnsFor(
          constraints.maxWidth - endInset,
          textScaler,
        );
        bool has(TitleProperty property) => kept.contains(property);
        return MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Container(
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
                  const SizedBox(
                    width: ListColumns.status,
                    child: _Caption(
                      label: 'Status',
                      sorted: null,
                      onPressed: null,
                    ),
                  ),
                if (has(TitleProperty.episodes)) ...[
                  // over the counts, past the season caps' slot
                  const SizedBox(width: ListColumns.seasonSlot),
                  caption(
                    SortBy.episodes,
                    'Episodes',
                    width: ListColumns.episodes - ListColumns.seasonSlot,
                    property: TitleProperty.episodes,
                  ),
                ],
                if (has(TitleProperty.malScore))
                  caption(
                    SortBy.malScore,
                    'MAL',
                    width: ListColumns.mal,
                    property: TitleProperty.malScore,
                  ),
                if (has(TitleProperty.yourScore))
                  caption(
                    SortBy.yourScore,
                    ListColumns.yourScoreLabel,
                    width: ListColumns.yourScore(textScaler),
                    centred: true,
                    property: TitleProperty.yourScore,
                  ),
                if (has(TitleProperty.type))
                  plain('Type', ListColumns.type, TitleProperty.type),
                if (has(TitleProperty.year))
                  plain('Year', ListColumns.year, TitleProperty.year),
                const SizedBox(width: ListColumns.trail),
              ],
            ),
          ),
        );
      },
    );
  }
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
                  SortArrow(sort: sorted),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
