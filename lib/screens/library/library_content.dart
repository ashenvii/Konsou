import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/hold_while_scrolling.dart';
import '../../components/message.dart';
import '../../components/presence.dart';
import '../../components/skeleton_swap.dart';
import '../../library/kept_result.dart';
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
    required this.found,
    required this.all,
    required this.loadedRows,
    required this.failed,
    required this.tab,
    required this.sort,
    required this.layout,
    required this.kept,
    required this.panelOpen,
    required this.finding,
    required this.filter,
    required this.viewKey,
    required this.columns,
    required this.gridDisplay,
    required this.rest,
    required this.onOpen,
    this.onImport,
    this.onSignIn,
    this.onSearch,
  });

  /// The rows after find, before the filters; null while loading.
  final List<LibraryRow>? found;

  /// The rows after find and the filters; null while loading.
  final List<LibraryRow>? all;

  /// Goes to where a list can be brought in, for an empty Library.
  final VoidCallback? onImport;

  /// Goes to where Google Drive is signed in to, for the same.
  final VoidCallback? onSignIn;

  /// Looks for Find's words among all anime.
  final VoidCallback? onSearch;

  /// The rows before either; null while loading.
  final List<LibraryRow>? loadedRows;
  final bool failed;
  final LibraryTab tab;
  final LibrarySort sort;
  final LibraryLayout layout;
  final Set<String> kept;
  final bool panelOpen;

  final bool finding;
  final LibraryFilter filter;

  /// What a new status, sort, view or search changes, so the rows fade in.
  final String viewKey;
  final ListColumns columns;
  final GridDisplay gridDisplay;

  /// The top's height: the room over the first row, and where the scrollbar
  /// starts.
  final double rest;
  final ValueChanged<LibraryRow> onOpen;

  @override
  ConsumerState<LibraryContent> createState() => _LibraryContentState();
}

class _LibraryContentState extends ConsumerState<LibraryContent> {
  // the place each entry's row had when a quick panel opened or an edit was
  // made, so the edit does not move the row out from under the pointer
  Map<String, int>? _heldOrder;

  // the rows as the last build that was not holding sorted them: the order a
  // hold starts from, since the build that sees the edit may already move it
  List<LibraryRow>? _lastSorted;

  // the view the hold began in, and the scroll place it began at
  String? _heldView;
  double? _heldAt;
  double _pixels = 0;

  String get _view => '${widget.viewKey} ${widget.filter.hashCode}';

  List<LibraryRow> _hold(List<LibraryRow> rows, {required bool hold}) {
    if (!hold) {
      _heldOrder = null;
      _heldView = null;
      _heldAt = null;
      _lastSorted = rows;
      return rows;
    }
    final starts = _heldOrder == null;
    final order = _heldOrder ??= {
      for (final (i, row) in (_lastSorted ?? rows).indexed)
        for (final id in row.entryIds) id: i,
    };
    _heldView ??= _view;
    _heldAt ??= _pixels;
    // the rows as they were when it began are already in its order
    if (identical(rows, _lastSorted) || (starts && _lastSorted == null)) {
      return rows;
    }
    // rows that were not there when it began go after the rest
    int placeOf(LibraryRow row) =>
        order[row.entryId] ??
        row.entryIds.map((id) => order[id]).nonNulls.firstOrNull ??
        order.length;
    return _inOrder.read((
      rows,
      order,
    ), () => [...rows]..sort((a, b) => placeOf(a).compareTo(placeOf(b))));
  }

  // rows an edit left in place settle into their order once the status, sort,
  // view, search or filter is new, or the list is scrolled a screen away
  bool get _settled =>
      widget.kept.isNotEmpty && _heldView != null && _heldView != _view;

  void _settle() => SchedulerBinding.instance.addPostFrameCallback((_) {
    if (mounted) ref.invalidate(libraryKeptProvider);
  });

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;
    final metrics = notification.metrics;
    _pixels = metrics.pixels;
    final at = _heldAt;
    if (notification is ScrollUpdateNotification &&
        at != null &&
        widget.kept.isNotEmpty &&
        (metrics.pixels - at).abs() > metrics.viewportDimension) {
      _settle();
    }
    return false;
  }

  // sorted before it is filtered, so a step of a filter sorts nothing
  final _sorted = KeptResult<List<LibraryRow>>();
  final _filtered = KeptResult<List<LibraryRow>>();
  final _inOrder = KeptResult<List<LibraryRow>>();

  // the room over the first row, told to the scroll view by itself: it moves
  // as the line of filters slides, and the rows are not built again for it
  late final _topRoom = ValueNotifier<double>(widget.rest);

  @override
  void didUpdateWidget(LibraryContent old) {
    super.didUpdateWidget(old);
    _topRoom.value = widget.rest;
    // the new view starts at its top and does not say so by a scroll
    if (old.viewKey != widget.viewKey) _pixels = 0;
  }

  @override
  void dispose() {
    _topRoom.dispose();
    super.dispose();
  }

  // the same list widget when nothing it shows has changed, so a rebuild
  // above it (a quick panel or a title's page opening or closing) does not
  // build every row on screen again
  final _list = KeptResult<Widget>();

  // one callback for good: a route hands a new one each time it builds
  void _open(LibraryRow row) => widget.onOpen(row);
  void _search() => widget.onSearch?.call();
  void _showAll() =>
      ref.read(libraryTabChoiceProvider.notifier).select(LibraryTab.all);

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
                lettered: isLettered(widget.sort),
              ),
      ),
      child: all == null ? const SizedBox.shrink() : _rows(all),
    );
  }

  Widget _rows(List<LibraryRow> all) {
    final settled = _settled;
    if (settled) _settle();
    final found = widget.found!;
    // a new filter lets go of the rows an edit left in view
    final kept = settled ? const <String>{} : widget.kept;
    final sorted = _sorted.read(
      (found, widget.tab, kept, widget.sort),
      () =>
          sortRows(filterRowsByTab(found, widget.tab, keep: kept), widget.sort),
    );
    final shown = _filtered.read((
      sorted,
      widget.filter,
      kept,
    ), () => filterRows(sorted, widget.filter, keep: kept));
    // a new status, sort, view or search fades the new rows in instead of
    // cutting to them
    return NotificationListener<ScrollNotification>(
      onNotification: _onScroll,
      child: Presence(
        key: ValueKey('fade ${widget.viewKey}'),
        visible: true,
        startShown: widget.viewKey == _firstView,
        child: HoldWhileScrolling(
          // the view is in the key too: swapping the scroll view mid-scroll
          // would never report that scroll's end
          key: ValueKey(widget.viewKey),
          value: (
            rows: RowsSnapshot(
              _hold(
                shown,
                hold: widget.panelOpen || (widget.kept.isNotEmpty && !settled),
              ),
            ),
            kept: widget.kept,
          ),
          builder: (context, held) {
            final rows = held.rows.rows!;
            final message = widget.loadedRows!.isEmpty || rows.isEmpty;
            final clearFilters = ref.read(libraryFilterChoiceProvider.notifier);
            // the filters are why it is empty only if the tab has rows
            // without them
            final filtered =
                rows.isEmpty &&
                !widget.filter.isEmpty &&
                filterRowsByTab(widget.found!, widget.tab).isNotEmpty;
            // what the other statuses have of it
            final elsewhere = rows.isEmpty ? all.length : 0;
            final inputs = (
              held.rows,
              held.kept,
              widget.loadedRows!.isEmpty,
              widget.finding,
              filtered,
              elsewhere,
              widget.filter,
              clearFilters,
              widget.layout,
              widget.sort,
              widget.columns.display,
              widget.columns.rowHeight,
              widget.gridDisplay,
              widget.tab,
              widget.onSearch != null,
            );
            final list = _list.read(
              inputs,
              () => LibraryRowList(
                rows: rows,
                libraryIsEmpty: widget.loadedRows!.isEmpty,
                finding: widget.finding,
                filtered: filtered,
                onClearFilters: clearFilters.clearAll,
                onImport: widget.onImport,
                onSignIn: widget.onSignIn,
                tab: widget.tab,
                elsewhere: elsewhere,
                onShowAll: _showAll,
                // the words change without the rows being built again
                onSearch: widget.onSearch == null ? null : _search,
                restart: widget.filter,
                layout: widget.layout,
                sort: widget.sort,
                columns: widget.columns,
                gridDisplay: widget.gridDisplay,
                topInset: _topRoom,
                onOpen: _open,
              ),
            );
            return Padding(
              // a message has no scroll view to take the room itself
              padding: EdgeInsets.only(top: message ? widget.rest : 0),
              child: list,
            );
          },
        ),
      ),
    );
  }
}
