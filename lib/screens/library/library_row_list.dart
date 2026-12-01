import 'package:flutter/widgets.dart';

import '../../app/score_fill.dart';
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
    required this.layout,
    required this.sort,
    required this.onOpen,
    this.columns = const ListColumns(),
    this.gridDisplay = const GridDisplay(),
    this.showStatus = true,
    this.keptIds = const {},
    this.topInset = 0,
    this.pinned = 0,
    this.dimmed = false,
    this.restart,
  });

  /// A new one sends the rows back to the top without building them anew,
  /// as a new filter does.
  final Object? restart;

  /// A quick panel is open: every cover but its title's is grey.
  final bool dimmed;

  final List<LibraryRow> rows;

  final bool libraryIsEmpty;

  final bool finding;

  /// Filters are on, so an empty list says so and offers to clear them.
  final bool filtered;
  final VoidCallback? onClearFilters;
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
  /// under once it has folded to [pinned] high.
  final double topInset;
  final double pinned;
  final ValueChanged<LibraryRow> onOpen;

  @override
  Widget build(BuildContext context) {
    if (libraryIsEmpty) {
      return Message('Your library is empty.', padding: libraryMessagePadding);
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

    if (isLettered(sort)) {
      return LetteredRows(
        rows: rows,
        layout: layout,
        letters: readLetterOrder(sort),
        rowHeight: columns.rowExtent,
        gridDisplay: gridDisplay,
        topInset: topInset,
        pinned: pinned,
        restart: restart,
        itemBuilder: _item,
      );
    }
    return _plain();
  }

  Widget _plain() {
    // rows a screen either side are built, so they load ahead of the view
    const ahead = ScrollCacheExtent.viewport(1);
    return SmoothScroll(
      restart: restart,
      builder: (context, controller) => layout == LibraryLayout.grid
          ? LayoutBuilder(
              builder: (context, constraints) => GridView.builder(
                controller: controller,
                scrollCacheExtent: ahead,
                // room above the first row for a hovered card's lift
                padding: PageFrame.content.copyWith(
                  top: topInset + Tokens.cardLift,
                ),
                gridDelegate: GridLayout.forWidth(
                  constraints.maxWidth - PageFrame.content.horizontal,
                  textScaler: MediaQuery.textScalerOf(context),
                  display: gridDisplay,
                ).delegate,
                itemCount: rows.length,
                itemBuilder: (context, index) => _item(context, rows[index]),
              ),
            )
          : ListView.builder(
              controller: controller,
              scrollCacheExtent: ahead,
              // the same room on the right as Name gives its letter strip,
              // so a row is as wide under every sort
              padding: PageFrame.content.copyWith(
                top: topInset,
                right: PageFrame.content.right + LetteredRows.stripGutter,
              ),
              itemExtent: columns.rowExtent,
              itemCount: rows.length,
              itemBuilder: (context, index) => _item(context, rows[index]),
            ),
    );
  }

  Widget _item(BuildContext context, LibraryRow row) {
    final grid = layout == LibraryLayout.grid;
    final item = LibraryRowMenu(
      row: row,
      onOpen: onOpen,
      grid: grid,
      columns: columns,
      builder: (context, handle) => grid
          ? LibraryGridCard(
              row: row,
              showStatus: showStatus || keptIds.contains(row.entryId),
              display: gridDisplay,
              onOpen: () => onOpen(row),
              onContextMenu: (_) => openQuickPanel(context, handle, grid: true),
              held: handle.isOpen,
              faded: dimmed && !handle.isOpen,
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
                menuShown: handle.isOpen,
                faded: dimmed && !handle.isOpen,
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
