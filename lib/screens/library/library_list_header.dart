import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';
import 'list_caption.dart';
import 'list_columns.dart';

/// The bar over the Library list that names its columns, a hairline under
/// it and no fill of its own: the page's top gives it one once scrolled
/// (`LibraryTop`). Name, Episodes, MAL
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
    this.showStatus = true,
    this.funnel,
  });

  /// The funnel beside [property]'s caption, told whether the pointer is
  /// over the captions; null for none.
  final Widget? Function(TitleProperty property, {required bool shown})? funnel;

  final ListColumns columns;

  /// Off on a tab of one status: no Status column.
  final bool showStatus;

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

    // the caption, and its column's funnel right after its name when it has
    // one. With no funnel the whole cell is the caption; with one the two
    // sit together at the cell's start, or its middle when [centred]
    Widget cell(
      String label, {
      SortBy? column,
      bool centred = false,
      TitleProperty? property,
    }) {
      final funnel = property == null
          ? null
          : widget.funnel?.call(property, shown: _hovered);
      final alignment = centred ? Alignment.center : Alignment.centerLeft;
      final caption = ListCaption(
        label: label,
        sorted: column != null && shown.by == column ? shown : null,
        onPressed: column == null ? null : () => onPick(column),
        alignment: funnel == null ? alignment : null,
      );
      if (funnel == null) return caption;
      return Align(
        alignment: alignment,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(child: caption),
            funnel,
          ],
        ),
      );
    }

    Widget caption(
      SortBy column,
      String label, {
      double? width,
      bool centred = false,
      TitleProperty? property,
    }) {
      final child = cell(
        label,
        column: column,
        centred: centred,
        property: property,
      );
      return width == null
          ? Expanded(child: child)
          : SizedBox(width: width, child: child);
    }

    Widget plain(String label, double width, TitleProperty property) =>
        SizedBox(
          width: width,
          child: cell(label, property: property),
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
          // the hairline is drawn behind the keys, not around them, so
          // they keep a full control height
          child: SizedBox(
            height: Tokens.controlHeight,
            child: Stack(
              children: [
                const Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  height: 1,
                  child: ColoredBox(color: Tokens.line),
                ),
                Padding(
                  padding: EdgeInsets.only(right: endInset),
                  child: Row(
                    children: [
                      SizedBox(width: columns.lead),
                      caption(SortBy.name, 'Anime name'),
                      const SizedBox(width: Tokens.space3),
                      if (has(TitleProperty.status) && showStatus)
                        // drawn as a caption, but status is not a sort
                        SizedBox(
                          width: ListColumns.status,
                          child: cell('Status'),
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
              ],
            ),
          ),
        );
      },
    );
  }
}
