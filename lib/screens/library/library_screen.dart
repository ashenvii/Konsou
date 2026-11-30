import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/dithered_gradient.dart';
import '../../components/hold_while_scrolling.dart';
import '../../components/message.dart';
import '../../components/motion.dart';
import '../../components/page_frame.dart';
import '../../components/presence.dart';
import '../../components/scroll_through_popovers.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'caption_funnel.dart';
import 'filter_field_control.dart';
import 'filters_on_line.dart';
import 'grid_display_panel.dart';
import 'grid_layout.dart';
import 'library_filter_bar.dart';
import 'library_filter_key.dart';
import 'library_find.dart';
import 'list_display_panel.dart';
import 'library_row_list.dart';
import 'library_skeleton.dart';
import 'library_sort_key.dart';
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

  // the press on the Filter key, which the heading leaves to the key
  int? _filterKeyPointer;

  // how many of the top's popovers are open, and where the rows are
  // scrolled to. While one is open the top holds its fold, so the key it
  // hangs from never moves out from under it
  int _menusOpen = 0;
  double _pixels = 0;

  void _menuOpen(bool open) {
    if (open) {
      _menusOpen++;
      return;
    }
    // counted down after the frame: the click that closed a dropdown must
    // still find it open when the filter bar and the heading hear it, in
    // whatever order they do, and the close can come mid-build
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _menusOpen--;
      if (mounted && _menusOpen == 0) _showScrolled(_pixels);
    });
  }

  // the order the rows had when a quick panel opened, so an edit made in it
  // does not move the row out from under it
  List<String>? _heldOrder;

  @override
  void dispose() {
    _fold.dispose();
    _covering.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _showScrolled(notification.metrics.pixels);
    }
    return false;
  }

  void _showScrolled(double pixels) {
    _pixels = pixels;
    if (_menusOpen > 0) {
      _covering.value = pixels > 0;
      return;
    }
    _fold.value = (pixels / LibraryTop.foldTravel(line: _line)).clamp(0.0, 1.0);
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

  // how tall the line of filters that are on is now, as it slides
  double _line = 0;

  @override
  Widget build(BuildContext context) {
    final filter = ref.watch(libraryFilterChoiceProvider);
    final loaded = ref.watch(
      libraryRowsProvider.select((rows) => rows.value != null),
    );
    final textScaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // the line takes its room only while it fits on one line
        final fits =
            FiltersOnLine.widthFor(filter, textScaler) <=
            width - PageFrame.content.horizontal;
        final wanted = loaded && !filter.isEmpty;
        return TweenAnimationBuilder<double>(
          tween: Tween(end: wanted && fits ? FiltersOnLine.height : 0),
          duration: chooseMotionDuration(context, Tokens.motionSlide),
          curve: Curves.easeOut,
          builder: (context, line, _) => _page(
            context,
            width: width,
            line: line,
            lineFolded: wanted && !fits,
          ),
        );
      },
    );
  }

  // the grid's Display, told how many cards go across now, as the grid lays
  // them out (Name's letter strip takes its room)
  Widget _gridPanel({
    required double width,
    required LibrarySort sort,
    required GridDisplay display,
    required ValueChanged<TitleProperty> onToggle,
    required ValueChanged<int?> onPerRow,
  }) {
    final layout = GridLayout.forWidth(
      width -
          PageFrame.content.horizontal -
          (isLettered(sort) ? LetteredRows.stripGutter : 0),
      textScaler: MediaQuery.textScalerOf(context),
      display: display,
    );
    return GridDisplayPanel(
      display: display,
      onToggle: onToggle,
      onPerRow: onPerRow,
      perRow: layout.columns,
    );
  }

  /// The page, [width] wide, with the line of filters [line] tall;
  /// [lineFolded] when it does not fit, so the Filter key carries an X
  /// instead.
  Widget _page(
    BuildContext context, {
    required double width,
    required double line,
    required bool lineFolded,
  }) {
    _line = line;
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
    // the list always has its header bar
    final bar = list;
    final matches = ref.watch(libraryFindMatchesProvider).value;
    final filter = ref.watch(libraryFilterChoiceProvider);
    final filtersOpen = ref.watch(libraryFilterBarOpenProvider);
    // find narrows the rows first, then the filters, so the counts follow both
    final found = loadedRows == null
        ? null
        : filterRowsByFind(loadedRows, matches);
    final all = found == null ? null : filterRows(found, filter);
    final counts = all == null ? null : countTabs(all);
    final rest = LibraryTop.restHeight(list: bar, line: line);
    final pinned = LibraryTop.pinnedHeight(list: bar, line: line);
    // an open Find or filter bar unfolds it, so neither is ever hidden
    final folds = bar && all != null && find == null && !filtersOpen;

    // a new status, sort, view or search starts at the top, unfolded, with
    // its rows faded in. A new filter starts at the top too, but keeps the
    // rows it has, so nothing flashes; opening the bar keeps the place
    final key = '$tab $sort $layout $bar ${find ?? ''}';
    final shown = '$key ${filter.hashCode}';
    if (shown != _shownKey) {
      _shownKey = shown;
      SchedulerBinding.instance.addPostFrameCallback((_) {
        if (mounted) _showScrolled(0);
      });
    }

    final sortChoice = ref.read(librarySortChoiceProvider.notifier);
    final listChoice = ref.read(libraryListDisplayChoiceProvider.notifier);
    final gridChoice = ref.read(libraryGridDisplayChoiceProvider.notifier);
    final filterChoice = ref.read(libraryFilterChoiceProvider.notifier);
    final showFilters = filtersOpen && found != null;
    final closeFilters = ref.read(libraryFilterBarOpenProvider.notifier).close;
    // in list view a shown column's filter is its caption's funnel, so the
    // bar leaves it out; a column the window drops gives it back to the bar
    final funnelled = !bar
        ? const <FilterField>{}
        : {
            for (final property in columns.columnsFor(
              width - PageFrame.content.horizontal - LetteredRows.stripGutter,
              MediaQuery.textScalerOf(context),
            ))
              ?captionFilter(property),
          };
    Widget fieldPanel(FilterField field) => FilterFieldPanel(
      control: FilterFieldControl(
        field: field,
        rows: filterRowsByTab(found ?? const [], tab),
        filter: filter,
        onToggle: filterChoice.toggle,
        onRange: filterChoice.setRange,
      ),
      onClear: filterChoice.clear,
    );
    // a click anywhere on the heading closes the bar and still does its job,
    // save on the Filter key, which closes it itself. With one of the bar's
    // dropdowns open, the click only closes the dropdown
    // inside the filter bar's tap group, so the click is never held back
    final heading = TapRegion(
      groupId: LibraryFilterBar,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (event) {
          if (event.pointer != _filterKeyPointer && _menusOpen == 0) {
            closeFilters();
          }
        },
        child: Padding(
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
                    onSelect: ref
                        .read(libraryTabChoiceProvider.notifier)
                        .select,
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
                      LibrarySortKey(
                        sort: sort,
                        onPick: sortChoice.pickSort,
                        onOrder: sortChoice.pickOrder,
                      ),
                      const SizedBox(width: Tokens.space2),
                      Listener(
                        onPointerDown: (event) =>
                            _filterKeyPointer = event.pointer,
                        child: LibraryFilterKey(
                          count: filter.count,
                          open: filtersOpen,
                          onClear: lineFolded ? filterChoice.clearAll : null,
                          onPressed: ref
                              .read(libraryFilterBarOpenProvider.notifier)
                              .toggle,
                        ),
                      ),
                      const SizedBox(width: Tokens.space2),
                      LibraryViewKey(
                        layout: layout,
                        onLayout: ref
                            .read(libraryLayoutChoiceProvider.notifier)
                            .select,
                        display: (context) => list
                            ? ListDisplayPanel(
                                display: listDisplay,
                                onToggle: listChoice.toggle,
                                onRowHeight: listChoice.setRowHeight,
                              )
                            : _gridPanel(
                                width: width,
                                sort: sort,
                                display: gridDisplay,
                                onToggle: gridChoice.toggle,
                                onPerRow: gridChoice.setPerRow,
                              ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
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
                restart: filter,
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
            child: _topScope(
              child: LibraryTop(
                fold: _fold,
                folds: folds,
                covering: _covering,
                heading: heading,
                title: title,
                lineHeight: line,
                line: line == 0
                    ? null
                    : FiltersOnLine(
                        filter: filter,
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
                        funnel: (property, {required shown}) {
                          final field = captionFilter(property);
                          if (field == null || found == null) return null;
                          return CaptionFunnel(
                            name: formatFilterField(field),
                            on: filter.isOn(field),
                            shown: shown,
                            panel: (context) => fieldPanel(field),
                          );
                        },
                      )
                    : null,
              ),
            ),
          ),
          // the filter bar lies over the rows under the heading, so they
          // never move and still scroll under it; a click on them closes it
          // and goes no further. Its tap region is off as soon as it closes,
          // so a click while it fades out goes to the rows
          Positioned(
            top: LibraryTop.headingHeight,
            left: 0,
            right: 0,
            child: TapRegion(
              enabled: showFilters,
              groupId: LibraryFilterBar,
              consumeOutsideTaps: true,
              onTapOutside: (_) {
                // an open dropdown takes the click for itself
                if (_menusOpen == 0) closeFilters();
              },
              child: Presence(
                visible: showFilters,
                child: showFilters
                    ? _topScope(
                        child: LibraryFilterBar(
                          fields: [
                            for (final field in FilterField.values)
                              if (!funnelled.contains(field)) field,
                          ],
                          rows: filterRowsByTab(found, tab),
                          filter: filter,
                          onToggle: filterChoice.toggle,
                          onRange: filterChoice.setRange,
                          onClear: filterChoice.clear,
                          onClearAll: filterChoice.clearAll,
                        ),
                      )
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // the top's popovers leave the rows scrolling, and a tap in them counts as
  // inside the filter bar
  Widget _topScope({required Widget child}) => ScrollThroughPopovers(
    group: LibraryFilterBar,
    onOpen: _menuOpen,
    child: child,
  );
}
