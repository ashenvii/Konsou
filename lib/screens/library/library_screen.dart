import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/dithered_gradient.dart';
import '../../components/motion.dart';
import '../../components/page_frame.dart';
import '../../components/scroll_through_popovers.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'caption_funnel.dart';
import 'library_captions.dart';
import 'library_content.dart';
import 'library_filter_layer.dart';
import 'library_heading.dart';
import 'filters_on_line.dart';
import 'library_filter_bar.dart';
import 'library_status_switcher.dart';
import 'library_top.dart';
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

    final filterChoice = ref.read(libraryFilterChoiceProvider.notifier);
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
                child: LibraryContent(
                  all: all,
                  loadedRows: loadedRows,
                  failed: failed,
                  tab: tab,
                  sort: sort,
                  layout: layout,
                  kept: kept,
                  panelOpen: panelOpen,
                  finding: matches != null,
                  filter: filter,
                  viewKey: key,
                  columns: columns,
                  gridDisplay: gridDisplay,
                  rest: rest,
                  pinned: pinned,
                  onDiscover: widget.onDiscover,
                  onOpen: widget.onOpen,
                ),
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
                heading: LibraryHeading(
                  width: width,
                  tab: tab,
                  counts: counts,
                  sort: sort,
                  layout: layout,
                  filter: filter,
                  filtersOpen: filtersOpen,
                  lineFolded: lineFolded,
                  listDisplay: listDisplay,
                  gridDisplay: gridDisplay,
                  menusOpen: () => _menusOpen,
                ),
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
                    ? (lead) => LibraryCaptions(
                        lead: lead,
                        sort: sort,
                        columns: columns,
                        tab: tab,
                        filter: filter,
                        found: found,
                      )
                    : null,
              ),
            ),
          ),
          LibraryFilterLayer(
            found: found,
            tab: tab,
            filter: filter,
            fields: [
              for (final field in FilterField.values)
                if (!funnelled.contains(field)) field,
            ],
            menusOpen: () => _menusOpen,
            onMenuOpen: _menuOpen,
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
