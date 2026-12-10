import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/dithered_gradient.dart';
import '../../components/motion.dart';
import '../../components/scroll_through_popovers.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'library_captions.dart';
import 'library_content.dart';
import 'library_filter_layer.dart';
import 'library_heading.dart';
import 'filters_on_line.dart';
import 'library_filter_bar.dart';
import 'library_top.dart';
import 'list_columns.dart';

/// The Library screen.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key, required this.onOpen});

  final ValueChanged<LibraryRow> onOpen;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  // how far the scrim of the top is in, 0 to 1 over the first pixels the rows
  // scroll under it. It stops changing past that, so a long scroll rebuilds
  // nothing
  final _lift = ValueNotifier<double>(0);
  String? _shownKey;

  // how many of the top's popovers are open
  int _menusOpen = 0;

  void _menuOpen(bool open) {
    if (open) {
      _menusOpen++;
      return;
    }
    // counted down after the frame: the click that closed a dropdown must
    // still find it open when the filter bar and the heading hear it, in
    // whatever order they do, and the close can come mid-build
    SchedulerBinding.instance.addPostFrameCallback((_) => _menusOpen--);
  }

  @override
  void dispose() {
    _lift.dispose();
    super.dispose();
  }

  bool _onScroll(ScrollNotification notification) {
    if (notification.depth == 0 && notification.metrics.axis == Axis.vertical) {
      _showScrolled(notification.metrics.pixels);
    }
    return false;
  }

  void _showScrolled(double pixels) =>
      _lift.value = (pixels / Tokens.topRamp).clamp(0.0, 1.0);

  @override
  Widget build(BuildContext context) {
    // Find's index builds while the page is open, so the first letter typed
    // finds it ready. Listened to, not watched: nothing redraws when it lands
    ref.listen(entrySearchProvider, (_, _) {});
    final filter = ref.watch(libraryFilterChoiceProvider);
    final loaded = ref.watch(
      libraryRowsProvider.select((rows) => rows.value != null),
    );
    return LayoutBuilder(
      builder: (context, constraints) => TweenAnimationBuilder<double>(
        tween: Tween(end: loaded && !filter.isEmpty ? FiltersOnLine.height : 0),
        duration: chooseMotionDuration(context, Tokens.motionSlide),
        curve: Curves.easeOut,
        builder: (context, line, _) =>
            _page(context, width: constraints.maxWidth, line: line),
      ),
    );
  }

  /// The page, [width] wide, with the line of filters [line] tall.
  Widget _page(
    BuildContext context, {
    required double width,
    required double line,
  }) {
    final loadedRows = ref.watch(libraryShownRowsProvider);
    final failed = ref.watch(
      libraryRowsProvider.select((rows) => rows.hasError),
    );
    final tab = ref.watch(libraryTabChoiceProvider);
    final sort = ref.watch(librarySortChoiceProvider).value ?? recentFirst;
    final kept = ref.watch(libraryKeptProvider);
    final layout =
        ref.watch(libraryLayoutChoiceProvider).value ?? LibraryLayout.grid;
    final find = ref.watch(libraryFindChoiceProvider);
    final panelOpen = ref.watch(
      libraryPanelOpenProvider.select((panels) => panels.up > 0),
    );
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
    final rest = LibraryTop.height(list: bar, line: line);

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
                  padding: MediaQuery.paddingOf(context).copyWith(top: rest),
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
                lift: _lift,
                heading: LibraryHeading(
                  width: width,
                  tab: tab,
                  counts: counts,
                  sort: sort,
                  layout: layout,
                  filter: filter,
                  filtersOpen: filtersOpen,
                  listDisplay: listDisplay,
                  gridDisplay: gridDisplay,
                  menusOpen: () => _menusOpen,
                ),
                lineHeight: line,
                // in the filter bar's tap group: the bar opens under the line,
                // and its chips and Clear all work without closing the bar
                line: line == 0
                    ? null
                    : TapRegion(
                        groupId: LibraryFilterBar,
                        child: FiltersOnLine(
                          filter: filter,
                          onClear: filterChoice.clear,
                          onClearAll: filterChoice.clearAll,
                        ),
                      ),
                captions: bar
                    ? LibraryCaptions(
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
            lineHeight: line,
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
