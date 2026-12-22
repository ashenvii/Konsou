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
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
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
    required this.layout,
    required this.sort,
    required this.onOpen,
    this.columns = const ListColumns(),
    this.gridDisplay = const GridDisplay(),
    this.showStatus = true,
    this.keptIds = const {},
    this.topInset = 0,
    this.restart,
  });

  /// A new one sends the rows back to the top without building them anew,
  /// as a new filter does.
  final Object? restart;

  final List<LibraryRow> rows;

  final bool libraryIsEmpty;

  final bool finding;

  /// Filters are on, so an empty list says so and offers to clear them.
  final bool filtered;
  final VoidCallback? onClearFilters;

  /// Goes to where a list can be brought in, offered in an empty Library.
  final VoidCallback? onImport;
  final LibraryLayout layout;

  /// The sort [rows] are already in.
  final LibrarySort sort;

  /// The list's columns and row height, from its Display.
  final ListColumns columns;

  /// What a grid card shows and how many go across, from the grid's Display.
  final GridDisplay gridDisplay;

  /// A tab that mixes statuses, so rows and cards name each one.
  final bool showStatus;

  /// Rows kept in view after an edit moved them out of the tab: a card
  /// names their status even on a tab of one status.
  final Set<String> keptIds;

  /// Room above the first row for the page's top, which the rows scroll
  /// under.
  final double topInset;
  final ValueChanged<LibraryRow> onOpen;

  @override
  Widget build(BuildContext context) {
    if (libraryIsEmpty) {
      return Message(
        'Your library is empty.',
        padding: libraryMessagePadding,
        action: onImport == null
            ? null
            : AppButton(
                label: 'Import a list',
                kind: ButtonKind.secondary,
                onPressed: onImport,
              ),
      );
    }
    if (rows.isEmpty && filtered) {
      return Message(
        'Nothing here matches.',
        padding: libraryMessagePadding,
        action: AppButton(
          label: 'Clear filters',
          kind: ButtonKind.secondary,
          onPressed: onClearFilters,
        ),
      );
    }
    if (rows.isEmpty) {
      return Message(
        finding ? 'Nothing matches that.' : 'Nothing here.',
        padding: libraryMessagePadding,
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
    return layout == LibraryLayout.grid ? list : RowGlideScope(child: list);
  }

  Widget _plain() {
    // rows a screen either side are built, so they load ahead of the view
    const ahead = ScrollCacheExtent.viewport(1);
    // room above the first row, with a hovered card's lift
    final above =
        topInset + (layout == LibraryLayout.grid ? Tokens.cardLift : 0);
    return SmoothScroll(
      restart: restart,
      coveredTop: above,
      builder: (context, controller) => layout == LibraryLayout.grid
          ? LayoutBuilder(
              builder: (context, constraints) {
                final cards = GridLayout.forWidth(
                  constraints.maxWidth - PageFrame.content.horizontal,
                  textScaler: MediaQuery.textScalerOf(context),
                  windowWidth: MediaQuery.sizeOf(context).width,
                  display: gridDisplay,
                );
                return ScrollToLit(
                  rows: rows,
                  controller: controller,
                  coveredTop: above,
                  findPlace: (index) => (
                    top: above + cards.findTop(index),
                    height: cards.cardHeight,
                  ),
                  child: GridView.builder(
                    controller: controller,
                    scrollCacheExtent: ahead,
                    padding: PageFrame.content.copyWith(top: above),
                    gridDelegate: cards.delegate,
                    itemCount: rows.length,
                    itemBuilder: (context, index) =>
                        _item(context, rows[index]),
                  ),
                );
              },
            )
          : ScrollToLit(
              rows: rows,
              controller: controller,
              coveredTop: above,
              findPlace: (index) => (
                top: above + index * columns.rowExtent,
                height: columns.rowExtent,
              ),
              child: ListView.builder(
                controller: controller,
                scrollCacheExtent: ahead,
                // only Name's letter strip takes room on the right
                padding: PageFrame.content.copyWith(top: above),
                itemExtent: columns.rowExtent,
                itemCount: rows.length,
                itemBuilder: (context, index) => _item(context, rows[index]),
              ),
            ),
    );
  }

  Widget _item(BuildContext context, LibraryRow row) {
    final grid = layout == LibraryLayout.grid;
    final item = LitRow(
      row: row,
      layout: layout,
      child: LibraryRowMenu(
        row: row,
        onOpen: onOpen,
        grid: grid,
        columns: columns,
        builder: (context, handle, held) => grid
            ? LibraryGridCard(
                row: row,
                showStatus: showStatus || keptIds.contains(row.entryId),
                display: gridDisplay,
                onOpen: () => onOpen(row),
                onContextMenu: (_) =>
                    openQuickPanel(context, handle, grid: true),
                held: held,
              )
            : ScoreFill(
                malId: row.malId,
                pending: row.isScorePending,
                child: LibraryListRow(
                  row: row,
                  showStatus: showStatus,
                  columns: columns,
                  onOpen: () => onOpen(row),
                  onCheck: (done) => editLibraryRow(
                    context,
                    row,
                    (actions) => done
                        ? actions.setStatus(row.entryId, EntryStatus.completed)
                        : actions.uncheck(row.entryId),
                  ),
                  onContextMenu: (_) => openQuickPanel(
                    context,
                    handle,
                    grid: false,
                    columns: columns,
                  ),
                  menuShown: held,
                  menu: IconSquareButton(
                    icon: AppIcons.more,
                    label: 'More',
                    onPressed: () => openQuickPanel(
                      context,
                      handle,
                      grid: false,
                      columns: columns,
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
