import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/hold_while_scrolling.dart';
import '../../components/message.dart';
import '../../components/presence.dart';
import '../../components/skeleton_swap.dart';
import '../../library/library_display.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'library_row_list.dart';
import 'library_skeleton.dart';
import 'list_columns.dart';

/// What lies under the Library's top: a skeleton or a message while the rows
/// load, then the rows, faded in whenever the status, sort, view or search is
/// new.
class LibraryContent extends ConsumerStatefulWidget {
  const LibraryContent({
    super.key,
    required this.all,
    required this.loadedRows,
    required this.failed,
    required this.tab,
    required this.sort,
    required this.layout,
    required this.kept,
    required this.panelOpen,
    required this.dimmed,
    required this.finding,
    required this.filter,
    required this.viewKey,
    required this.columns,
    required this.gridDisplay,
    required this.rest,
    required this.pinned,
    required this.onOpen,
  });

  /// The rows after find and the filters; null while loading.
  final List<LibraryRow>? all;

  /// The rows before either; null while loading.
  final List<LibraryRow>? loadedRows;
  final bool failed;
  final LibraryTab tab;
  final LibrarySort sort;
  final LibraryLayout layout;
  final Set<String> kept;
  final bool panelOpen;

  /// A quick panel is up and not leaving: the other covers are grey.
  final bool dimmed;
  final bool finding;
  final LibraryFilter filter;

  /// What a new status, sort, view or search changes, so the rows fade in.
  final String viewKey;
  final ListColumns columns;
  final GridDisplay gridDisplay;

  /// The top's height, unfolded: the room over the first row.
  final double rest;

  /// The top's height, folded: where the scrollbar starts.
  final double pinned;
  final ValueChanged<LibraryRow> onOpen;

  @override
  ConsumerState<LibraryContent> createState() => _LibraryContentState();
}

class _LibraryContentState extends ConsumerState<LibraryContent> {
  // the order the rows had when a quick panel opened, so an edit made in it
  // does not move the row out from under it
  List<String>? _heldOrder;

  List<LibraryRow> _hold(List<LibraryRow> rows, {required bool hold}) {
    if (!hold) {
      _heldOrder = null;
      return rows;
    }
    final order = _heldOrder ??= [for (final row in rows) row.entryId];
    final place = {for (final (i, id) in order.indexed) id: i};
    // rows that were not there when it opened go after the rest
    return [...rows]..sort(
      (a, b) => (place[a.entryId] ?? order.length).compareTo(
        place[b.entryId] ?? order.length,
      ),
    );
  }

  // the view the rows first showed: it comes in with the skeleton's fade,
  // so it does not fade a second time
  String? _firstView;

  @override
  Widget build(BuildContext context) {
    final all = widget.all;
    if (all != null) {
      _firstView ??= widget.viewKey;
      // once another view has shown, coming back to the first one fades too
      if (_firstView != widget.viewKey) _firstView = '';
    }
    return SkeletonSwap(
      loading: all == null,
      alignment: Alignment.topLeft,
      skeleton: Padding(
        padding: EdgeInsets.only(top: widget.rest),
        child: widget.failed
            ? Message(
                'Your library could not be read.',
                padding: libraryMessagePadding,
              )
            : LibrarySkeleton(
                layout: widget.layout,
                columns: widget.columns,
                gridDisplay: widget.gridDisplay,
              ),
      ),
      child: all == null ? const SizedBox.shrink() : _rows(all),
    );
  }

  Widget _rows(List<LibraryRow> all) {
    final sorted = sortRows(
      filterRowsByTab(all, widget.tab, keep: widget.kept),
      widget.sort,
    );
    // a new status, sort, view or search fades the new rows in instead of
    // cutting to them
    return Presence(
      key: ValueKey('fade ${widget.viewKey}'),
      visible: true,
      startShown: widget.viewKey == _firstView,
      child: HoldWhileScrolling(
        // the view is in the key too: swapping the scroll view mid-scroll
        // would never report that scroll's end
        key: ValueKey(widget.viewKey),
        value: (
          rows: RowsSnapshot(_hold(sorted, hold: widget.panelOpen)),
          kept: widget.kept,
        ),
        builder: (context, held) {
          final rows = held.rows.rows!;
          final message = widget.loadedRows!.isEmpty || rows.isEmpty;
          return Padding(
            // a message has no scroll view to take the room itself
            padding: EdgeInsets.only(top: message ? widget.rest : 0),
            child: LibraryRowList(
              rows: rows,
              libraryIsEmpty: widget.loadedRows!.isEmpty,
              finding: widget.finding,
              filtered: !widget.filter.isEmpty,
              onClearFilters: ref
                  .read(libraryFilterChoiceProvider.notifier)
                  .clearAll,
              restart: widget.filter,
              layout: widget.layout,
              sort: widget.sort,
              columns: widget.columns,
              gridDisplay: widget.gridDisplay,
              showStatus: widget.tab == LibraryTab.all,
              keptIds: held.kept,
              topInset: message ? 0 : widget.rest,
              pinned: widget.pinned,
              dimmed: widget.dimmed,
              onOpen: widget.onOpen,
            ),
          );
        },
      ),
    );
  }
}
