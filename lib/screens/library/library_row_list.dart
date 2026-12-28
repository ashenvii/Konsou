import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../../app/score_fill.dart';
import '../../components/row_glide.dart';
import '../../components/app_button.dart';
import '../../components/icon_square_button.dart';
import '../../components/message.dart';
import '../../components/page_frame.dart';
import '../../components/smooth_scroll.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/entry_status.dart';
import '../../library/letters.dart';
import '../../library/count_format.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'empty_library.dart';
import 'grid_layout.dart';
import 'library_grid_card.dart';
import 'lettered_rows.dart';
import 'library_list_row.dart';
import 'library_row_menu.dart';
import 'list_columns.dart';
import 'lit_row.dart';
import 'scroll_to_lit.dart';

/// Where a message in place of the Library's rows sits.
final libraryMessagePadding = PageFrame.content.copyWith(top: Tokens.space5);

/// The Library's rows, or a message when there are none or none match.
class LibraryRowList extends StatelessWidget {
  const LibraryRowList({
    super.key,
    required this.rows,
    required this.libraryIsEmpty,
    required this.finding,
    this.filtered = false,
    this.onClearFilters,
    this.onImport,
    this.onSignIn,
    required this.layout,
    required this.sort,
    required this.onOpen,
    this.columns = const ListColumns(),
    this.gridDisplay = const GridDisplay(),
    this.tab = LibraryTab.all,
    this.elsewhere = 0,
    this.onShowAll,
    this.onSearch,
    this.topInset = const AlwaysStoppedAnimation(0),
    this.restart,
  });

  /// A new one sends the rows back to the top without building them anew,
  /// as a new filter does.
  final Object? restart;

  final List<LibraryRow> rows;

  final bool libraryIsEmpty;

  final bool finding;

  /// The filters are why it is empty, so it says so and offers to clear them.
  final bool filtered;
  final VoidCallback? onClearFilters;

  /// Goes to where a list can be brought in, offered in an empty Library.
  final VoidCallback? onImport;

  /// Goes to where Google Drive is signed in to, offered beside it.
  final VoidCallback? onSignIn;
  final LibraryLayout layout;

  /// The sort [rows] are already in.
  final LibrarySort sort;

  /// The list's columns and row height, from its Display.
  final ListColumns columns;

  /// What a grid card shows and how many go across, from the grid's Display.
  final GridDisplay gridDisplay;

  /// The status that shows. All mixes them, so the list's rows name each one.
  final LibraryTab tab;

  /// How many titles All has to show where this status has none.
  final int elsewhere;
  final VoidCallback? onShowAll;

  /// Looks for Find's words among all anime.
  final VoidCallback? onSearch;

  /// Room above the first row for the page's top, which the rows scroll
  /// under. It moves without the rows being built again.
  final ValueListenable<double> topInset;
  final ValueChanged<LibraryRow> onOpen;

  // it scrolls as the rows do, so what follows the page's scroll hears that
  // it is at its top
  static Widget _alone(Widget message) => SingleChildScrollView(child: message);

  @override
  Widget build(BuildContext context) {
    if (libraryIsEmpty) {
      return EmptyLibrary(
        padding: libraryMessagePadding,
        onImport: onImport,
        onSignIn: onSignIn,
      );
    }
    if (rows.isEmpty && filtered) {
      return _alone(
        Message(
          'Nothing here matches.',
          padding: libraryMessagePadding,
          action: AppButton(
            label: 'Clear filters',
            kind: ButtonKind.secondary,
            onPressed: onClearFilters,
          ),
        ),
      );
    }
    if (rows.isEmpty) {
      return _alone(
        Message(
          elsewhere > 0
              ? 'Nothing in ${formatLibraryTab(tab)}${finding ? ' matches' : ''}.'
              : finding
              ? 'Nothing matches that.'
              : 'Nothing here.',
          padding: libraryMessagePadding,
          action: switch ((elsewhere, onSearch)) {
            (> 0, _) => AppButton(
              label: 'Show all ${formatCount(elsewhere)}',
              kind: ButtonKind.secondary,
              onPressed: onShowAll,
            ),
            (_, final search?) => AppButton(
              label: 'Search all anime',
              kind: ButtonKind.secondary,
              onPressed: search,
            ),
            _ => null,
          },
        ),
      );
    }

    final list = isLettered(sort)
        ? LetteredRows(
            rows: rows,
            layout: layout,
            letters: readLetterOrder(sort),
            rowHeight: columns.rowExtent,
            gridDisplay: gridDisplay,
            topInset: topInset,
            restart: restart,
            itemBuilder: _item,
          )
        : _plain();
    // the list's rows share one highlight that glides between them
    return layout.isGrid ? list : RowGlideScope(child: list);
  }

  Widget _plain() {
    return SmoothScroll(
      restart: restart,
      coveredTop: topInset,
      builder: (context, controller) => layout.isGrid
          ? LayoutBuilder(
              builder: (context, constraints) {
                final cards = GridLayout.of(
                  context,
                  pageWidth: constraints.maxWidth,
                  display: gridDisplay,
                );
                return ScrollToLit(
                  rows: rows,
                  controller: controller,
                  coveredTop: topInset,
                  findPlace: (index) => (
                    top: topInset.value + cards.findTop(index),
                    height: cards.cardHeight,
                  ),
                  child: _scroll(
                    controller,
                    padding: PageFrame.content,
                    sliver: SliverGrid.builder(
                      gridDelegate: cards.delegate,
                      itemCount: rows.length,
                      itemBuilder: (context, index) =>
                          _item(context, rows[index]),
                    ),
                  ),
                );
              },
            )
          : ScrollToLit(
              rows: rows,
              controller: controller,
              coveredTop: topInset,
              findPlace: (index) => (
                top: topInset.value + index * columns.rowExtent,
                height: columns.rowExtent,
              ),
              child: _scroll(
                controller,
                // only Name's letter strip takes room on the right
                padding: columns.pagePadding.copyWith(
                  bottom: PageFrame.content.bottom,
                ),
                sliver: SliverFixedExtentList.builder(
                  itemExtent: columns.rowExtent,
                  itemCount: rows.length,
                  itemBuilder: (context, index) => _item(context, rows[index]),
                ),
              ),
            ),
    );
  }

  Widget _scroll(
    ScrollController controller, {
    required EdgeInsets padding,
    required Widget sliver,
  }) => CustomScrollView(
    controller: controller,
    // rows a screen either side are built, so they load ahead of the view
    scrollCacheExtent: const ScrollCacheExtent.viewport(1),
    semanticChildCount: rows.length,
    slivers: [
      TopRoom(topInset),
      SliverPadding(padding: padding, sliver: sliver),
    ],
  );

  Widget _item(BuildContext context, LibraryRow row) {
    final grid = layout.isGrid;
    // a Wide card's cover is at its left, where its panel opens beside it
    Rect coverOf(Rect card) =>
        card.topLeft & LibraryGridCard.wideCoverSize(card.size);
    final cover = gridDisplay.wide ? coverOf : null;
    Future<void> check(bool done) => editLibraryRow(
      context,
      row,
      (actions) => done
          ? actions.setStatus(row.entryId, EntryStatus.completed)
          : actions.uncheck(row.entryId),
    );
    Future<void> plus() => editLibraryRow(
      context,
      row,
      (actions) => actions.addEpisode(row.entryId),
    );
    final item = LitRow(
      row: row,
      layout: layout,
      child: LibraryRowMenu(
        row: row,
        onOpen: onOpen,
        grid: grid,
        coverOf: grid ? cover : null,
        columns: columns,
        builder: (context, handle, held) => grid
            ? LibraryGridCard(
                row: row,
                display: gridDisplay,
                onOpen: () => onOpen(row),
                onCheck: check,
                onPlus: plus,
                onContextMenu: (_) =>
                    openQuickPanel(context, handle, grid: true, coverOf: cover),
                held: held,
              )
            : ScoreFill(
                malId: row.malId,
                pending: row.isScorePending,
                child: LibraryListRow(
                  row: row,
                  showStatus: tab == LibraryTab.all,
                  columns: columns,
                  onOpen: () => onOpen(row),
                  onCheck: check,
                  onContextMenu: (_) => openQuickPanel(
                    context,
                    handle,
                    grid: false,
                    columns: columns,
                  ),
                  menuShown: held,
                  // on a phone the row's one key does what is done most
                  menu: columns.phone && row.status.isWatching
                      ? IconSquareButton(
                          icon: AppIcons.plus,
                          label: 'One episode more',
                          onPressed: plus,
                        )
                      : IconSquareButton(
                          icon: AppIcons.more,
                          label: 'More',
                          selected: handle.isOpen,
                          onPressed: () => openQuickPanel(
                            context,
                            handle,
                            grid: false,
                            endOf: columns.menuKeyOf,
                          ),
                        ),
                ),
              ),
      ),
    );
    // the gap under a list row is outside its hover mark
    return grid
        ? item
        : Padding(
            padding: const EdgeInsets.only(bottom: ListColumns.rowGap),
            child: item,
          );
  }
}
