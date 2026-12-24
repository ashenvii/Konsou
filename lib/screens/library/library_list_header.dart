import 'dart:math';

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
  /// over that caption's column; null for none.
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
  // the column whose caption the pointer is over, so its funnel shows
  TitleProperty? _over;

  @override
  Widget build(BuildContext context) {
    final columns = widget.columns;
    final shown = widget.shown;
    final onPick = widget.onPick;
    final endInset = widget.endInset;
    final showStatus = widget.showStatus;

    LibrarySort? sortedBy(SortBy column) => shown.by == column ? shown : null;

    // a column's caption centred on its values' middle line; its sort arrow
    // and funnel hang off to its right, into the room after the column, so
    // the name itself stays on the line
    Widget column(TitleProperty property, double after, TextScaler textScaler) {
      final sort = switch (property) {
        TitleProperty.episodes => SortBy.episodes,
        TitleProperty.malScore => SortBy.malScore,
        TitleProperty.yourScore => SortBy.yourScore,
        _ => null,
      };
      final funnel = widget.funnel?.call(property, shown: _over == property);
      final lead =
          ListColumns.centreOf(property, textScaler) -
          ListColumns.captionWidth(property, textScaler) / 2;
      final cell = SizedBox(
        width: ListColumns.widthOf(property, textScaler) + after,
        child: Row(
          children: [
            SizedBox(width: max(0, lead)),
            Flexible(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: ListCaption(
                      label: formatProperty(property),
                      sorted: sort == null ? null : sortedBy(sort),
                      onPressed: sort == null ? null : () => onPick(sort),
                    ),
                  ),
                  ?funnel,
                ],
              ),
            ),
          ],
        ),
      );
      return MouseRegion(
        onEnter: (_) => setState(() => _over = property),
        onExit: (_) {
          if (_over == property) setState(() => _over = null);
        },
        child: cell,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final textScaler = MediaQuery.textScalerOf(context);
        final kept = columns.columnsFor(
          constraints.maxWidth - endInset,
          textScaler,
        );
        final drawn = [
          for (final property in listProperties)
            if (kept.contains(property) &&
                (property != TitleProperty.status || showStatus))
              property,
        ];
        final spare = columns.spareFor(
          constraints.maxWidth - endInset,
          textScaler,
          {...drawn},
        );
        // the hairline is drawn behind the keys, not around them, so they
        // keep a full control height
        return SizedBox(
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
                    Expanded(
                      child: ListCaption(
                        label: 'Anime name',
                        sorted: sortedBy(SortBy.name),
                        onPressed: () => onPick(SortBy.name),
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                    if (drawn.isEmpty)
                      const SizedBox(width: Tokens.space3 + ListColumns.trail)
                    else ...[
                      SizedBox(width: ListColumns.gap + spare),
                      for (final (i, property) in drawn.indexed)
                        column(
                          property,
                          // the last one's marks hang into the row's end
                          spare +
                              (i == drawn.length - 1
                                  ? ListColumns.trail
                                  : ListColumns.gap),
                          textScaler,
                        ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
