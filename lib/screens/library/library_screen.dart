import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/dithered_gradient.dart';
import '../../components/hold_while_scrolling.dart';
import '../../components/message.dart';
import '../../components/page_frame.dart';
import '../../components/presence.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'grid_display_panel.dart';
import 'library_filter_bar.dart';
import 'library_filter_key.dart';
import 'library_find.dart';
import 'list_display_panel.dart';
import 'library_row_list.dart';
import 'library_skeleton.dart';
import 'library_status_switcher.dart';
import 'library_top.dart';
import 'library_view_key.dart';
import 'lettered_rows.dart';
import 'list_columns.dart';

/// The Library screen.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({
    super.key,
    required this.onDiscover,
    required this.onOpen,
  });

  final VoidCallback onDiscover;
  final ValueChanged<LibraryRow> onOpen;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  // how far list view's top has folded, and whether rows lie under the top.
  // Each changes only when it moves, so a scroll past the fold rebuilds nothing
  final _fold = ValueNotifier<double>(0);
  final _covering = ValueNotifier<bool>(false);
  String? _shownKey;

  // the order the rows had when a quick panel opened, so an edit made in it
  // does not move the row out from under it
  List<String>? _heldOrder;

  @override
  void dispose() {
    _fold.dispose();
    _covering.dispose();
    super.dispose();
  }

  // how far the list's top slides as it folds, with the filter bar's height
  double _travel = LibraryTop.headingHeight;

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _showScrolled(notification.metrics.pixels);
    }
    return false;
  }

  void _showScrolled(double pixels) {
    _fold.value = (pixels / _travel).clamp(0.0, 1.0);
    _covering.value = pixels > 0;
  }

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

  @override
  Widget build(BuildContext context) {
    // a reload that found nothing new, or only flipped to loading, is not a rebuild
    final loadedRows = ref
        .watch(libraryRowsProvider.select((rows) => RowsSnapshot(rows.value)))
        .rows;
    final failed = ref.watch(
      libraryRowsProvider.select((rows) => rows.hasError),
    );
    final tab = ref.watch(libraryTabChoiceProvider);
    final sort = ref.watch(librarySortChoiceProvider).value ?? recentFirst;
    final kept = ref.watch(libraryKeptProvider);
    final layout =
        ref.watch(libraryLayoutChoiceProvider).value ?? LibraryLayout.grid;
    final find = ref.watch(libraryFindChoiceProvider);
    final panelOpen = ref.watch(libraryPanelOpenProvider) > 0;
    final list = layout == LibraryLayout.list;
    final listDisplay =
        ref.watch(libraryListDisplayChoiceProvider).value ??
        const ListDisplay();
    final gridDisplay =
        ref.watch(libraryGridDisplayChoiceProvider).value ??
        const GridDisplay();
    final columns = ListColumns(listDisplay);
    // the list's header bar, which its Display can turn off
    final bar = list && listDisplay.columnNames;
    final matches = ref.watch(libraryFindMatchesProvider).value;
    final filter = ref.watch(libraryFilterChoiceProvider);
    final filtersOpen = ref.watch(libraryFilterBarOpenProvider);
    final filtersHeight = filtersOpen
        ? LibraryFilterBar.heightFor(MediaQuery.textScalerOf(context))
        : 0.0;
    _travel = LibraryTop.foldTravel(filters: filtersHeight);
    // find narrows the rows first, then the filters, so the counts follow both
    final found = loadedRows == null
        ? null
        : filterRowsByFind(loadedRows, matches);
    final all = found == null ? null : filterRows(found, filter);
    final counts = all == null ? null : countTabs(all);
    final rest = LibraryTop.restHeight(list: bar, filters: filtersHeight);
    final pinned = LibraryTop.pinnedHeight(list: bar, filters: filtersHeight);
    // an open Find unfolds it, so the field is never hidden
    final folds = bar && all != null && find == null;

    // a new status, sort, view or search starts at the top, unfolded
    final key =
        '$tab $sort $layout $bar $filtersOpen ${filter.hashCode} ${find ?? ''}';
    if (key != _shownKey) {
      _shownKey = key;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showScrolled(0);
      });
    }

    final sortChoice = ref.read(librarySortChoiceProvider.notifier);
    final listChoice = ref.read(libraryListDisplayChoiceProvider.notifier);
    final gridChoice = ref.read(libraryGridDisplayChoiceProvider.notifier);
    final filterChoice = ref.read(libraryFilterChoiceProvider.notifier);
    final heading = Padding(
      padding: PageFrame.top,
      child: Row(
        children: [
          Expanded(
            // a window under the minimum width shrinks the heading instead of overflowing
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: LibraryStatusSwitcher(
                selected: tab,
                counts: counts,
                onSelect: ref.read(libraryTabChoiceProvider.notifier).select,
              ),
            ),
          ),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const LibraryFind(),
                  const SizedBox(width: Tokens.space2),
                  LibraryFilterKey(
                    count: filter.count,
                    open: filtersOpen,
                    onPressed: ref
                        .read(libraryFilterBarOpenProvider.notifier)
                        .toggle,
                  ),
                  const SizedBox(width: Tokens.space2),
                  LibraryViewKey(
                    layout: layout,
                    onLayout: ref
                        .read(libraryLayoutChoiceProvider.notifier)
                        .select,
                    display: (context) => list
                        ? ListDisplayPanel(
                            sort: sort,
                            display: listDisplay,
                            onOrdering: sortChoice.pickOrdering,
                            onToggle: listChoice.toggle,
                            onColumnNames: listChoice.toggleColumnNames,
                            onRowHeight: listChoice.setRowHeight,
                          )
                        : GridDisplayPanel(
                            sort: sort,
                            display: gridDisplay,
                            onOrdering: sortChoice.pickOrdering,
                            onToggle: gridChoice.toggle,
                            onCardsPerRow: gridChoice.setCardsPerRow,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
    // the folded top's short title opens the same status menu
    final title = FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.centerLeft,
      child: LibraryStatusSwitcher(
        compact: true,
        selected: tab,
        counts: counts,
        onSelect: ref.read(libraryTabChoiceProvider.notifier).select,
      ),
    );

    final Widget content;
    if (all == null) {
      content = Padding(
        padding: EdgeInsets.only(top: rest),
        child: failed
            ? Message(
                'Your library could not be read.',
                padding: libraryMessagePadding,
              )
            : LibrarySkeleton(
                layout: layout,
                columns: columns,
                gridDisplay: gridDisplay,
              ),
      );
    } else {
      final sorted = sortRows(filterRowsByTab(all, tab, keep: kept), sort);
      // a new status, sort, view or search fades the new rows in instead
      // of cutting to them
      content = Presence(
        key: ValueKey('fade $key'),
        visible: true,
        child: HoldWhileScrolling(
          // the view is in the key too: swapping the scroll view mid-scroll
          // would never report that scroll's end
          key: ValueKey(key),
          value: (
            rows: RowsSnapshot(_hold(sorted, hold: panelOpen)),
            kept: kept,
          ),
          builder: (context, held) {
            final rows = held.rows.rows!;
            final message = loadedRows!.isEmpty || rows.isEmpty;
            return Padding(
              // a message has no scroll view to take the room itself
              padding: EdgeInsets.only(top: message ? rest : 0),
              child: LibraryRowList(
                rows: rows,
                libraryIsEmpty: loadedRows.isEmpty,
                finding: matches != null,
                filtered: !filter.isEmpty,
                onClearFilters: filterChoice.clearAll,
                layout: layout,
                sort: sort,
                columns: columns,
                gridDisplay: gridDisplay,
                showStatus: tab == LibraryTab.all,
                keptIds: held.kept,
                topInset: message ? 0 : rest,
                pinned: pinned,
                dimmed: panelOpen,
                onDiscover: widget.onDiscover,
                onOpen: widget.onOpen,
              ),
            );
          },
        ),
      );
    }

    // the console's chassis behind the page, lighter at the top
    return DitheredGradient(
      top: Tokens.chassisTop,
      bottom: Tokens.chassisBottom,
      child: Stack(
        children: [
          Positioned.fill(
            child: NotificationListener<ScrollNotification>(
              onNotification: _onScroll,
              // the scrollbar's track starts under the folded top and never
              // moves: a track that followed the fold threw a dragged thumb
              // off the pointer. Over the unfolded list top, the top lets the
              // thumb's strip through
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: MediaQuery.paddingOf(context).copyWith(top: pinned),
                ),
                child: content,
              ),
            ),
          ),
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: LibraryTop(
              fold: _fold,
              folds: folds,
              covering: _covering,
              heading: heading,
              title: title,
              filtersHeight: filtersHeight,
              filters: !filtersOpen || found == null
                  ? null
                  : LibraryFilterBar(
                      rows: filterRowsByTab(found, tab),
                      filter: filter,
                      onToggle: filterChoice.toggle,
                      onRange: filterChoice.setRange,
                      onClear: filterChoice.clear,
                      onClearAll: filterChoice.clearAll,
                    ),
              captions: bar
                  ? (lead) => LibraryListHeader(
                      shown: sort,
                      onPick: sortChoice.pickCaption,
                      columns: columns,
                      endInset: LetteredRows.stripGutter,
                      showStatus: tab == LibraryTab.all,
                      lead: lead,
                    )
                  : null,
            ),
          ),
        ],
      ),
    );
  }
}
