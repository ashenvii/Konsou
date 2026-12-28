import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/motion.dart';
import '../../components/phone_window.dart';
import '../../components/scroll_through_popovers.dart';
import '../../design/tokens.dart';
import '../../library/kept_result.dart';
import '../../library/library_display.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'library_captions.dart';
import 'library_content.dart';
import 'library_heading.dart';
import 'filters_on_line.dart';
import 'library_filters.dart';
import 'library_top.dart';
import 'list_columns.dart';
import 'pull_to_sync.dart';

/// The Library screen.
class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({
    super.key,
    required this.onOpen,
    this.onImport,
    this.onSignIn,
    this.onSearch,
  });

  final ValueChanged<LibraryRow> onOpen;

  /// Goes to where a list can be brought in.
  final VoidCallback? onImport;

  /// Goes to where Google Drive is signed in to.
  final VoidCallback? onSignIn;

  /// Looks for words among all anime, when the list has nothing for them.
  final ValueChanged<String>? onSearch;

  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  // how far the scrim of the top is in, 0 to 1 over the first pixels the rows
  // scroll under it. It stops changing past that, so a long scroll rebuilds
  // nothing
  final _lift = ValueNotifier<double>(0);
  String? _shownKey;

  // the rows run into thousands, and the page builds again whenever a panel
  // opens or a title's page goes over it
  final _found = KeptResult<List<LibraryRow>?>();
  final _filtered = KeptResult<List<LibraryRow>?>();
  final _counts = KeptResult<Map<LibraryTab, int>?>();
  final _inTab = KeptResult<List<LibraryRow>?>();

  // the same widget while its rows are the same: the page builds on every
  // frame the line of filters slides, and each value there counts the rows
  final _filters = KeptResult<Widget>();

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
        builder: (context, line, _) {
          final beside =
              loaded &&
              ref.watch(libraryFilterOpenProvider) &&
              !hasFilterSheet(context);
          final rest = constraints.maxWidth - Tokens.filterPanelWidth;
          return PullToSync(
            top: LibraryTop.height(list: false, line: line),
            builder: (context, room, sign) => _page(
              context,
              room: room,
              sign: sign,
              // on the smallest phones the filters lie over the page: beside
              // them nothing on it could be read
              width: beside && rest >= Tokens.filterPageMinWidth
                  ? rest
                  : constraints.maxWidth,
              line: line,
              beside: beside,
            ),
          );
        },
      ),
    );
  }

  /// The page, [width] wide, with the line of filters [line] tall and the
  /// filters' controls [beside] it. A sync by a pull holds [room] open over the
  /// first row, with its [sign].
  Widget _page(
    BuildContext context, {
    required double width,
    required double line,
    required bool beside,
    required double room,
    required Widget sign,
  }) {
    final loadedRows = ref.watch(libraryShownRowsProvider);
    final failed = ref.watch(
      libraryRowsProvider.select((rows) => rows.hasError),
    );
    final tab = ref.watch(libraryTabChoiceProvider);
    final sort = ref.watch(librarySortProvider);
    final kept = ref.watch(libraryKeptProvider);
    final layout =
        ref.watch(libraryLayoutChoiceProvider).value ?? LibraryLayout.grid;
    final find = ref.watch(libraryFindChoiceProvider);
    final panelOpen = ref.watch(
      libraryPanelOpenProvider.select((panels) => panels.up > 0),
    );
    final wide = layout == LibraryLayout.wide;
    final phone = isPhone(context);
    final listDisplay =
        ref.watch(libraryListDisplayChoiceProvider).value ??
        const ListDisplay();
    final gridDisplay =
        ref
            .watch(
              libraryGridDisplayChoiceProvider(
                wide: wide,
                onSide: isPhoneOnSide(context),
              ),
            )
            .value ??
        GridDisplay.start(wide: wide);
    final columns = ListColumns(
      listDisplay,
      phone,
      MediaQuery.textScalerOf(context),
    );
    // the list always has its header bar, but on a phone the Sort and Filter
    // keys do its work and the rows need its room
    final bar = !layout.isGrid && !phone;
    final matches = ref.watch(libraryFindMatchesProvider).value;
    final filter = ref.watch(libraryFilterChoiceProvider);
    // find narrows the rows first, then the filters, so the counts follow both
    final found = _found.read((
      loadedRows,
      matches,
    ), () => loadedRows == null ? null : filterRowsByFind(loadedRows, matches));
    final all = _filtered.read((
      found,
      filter,
    ), () => found == null ? null : filterRows(found, filter));
    final counts = _counts.read((
      all,
    ), () => all == null ? null : countTabs(all));
    final inTab = _inTab.read((
      found,
      tab,
    ), () => found == null ? null : filterRowsByTab(found, tab));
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
    final page = Stack(
      children: [
        Positioned.fill(
          child: NotificationListener<ScrollNotification>(
            onNotification: _onScroll,
            // the scrollbar runs the page's full height, so its thumb goes
            // under the top's scrim as the rows do (owner, 2026-12-11)
            child: LibraryContent(
              found: found,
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
              rest: rest + room,
              onImport: widget.onImport,
              onSignIn: widget.onSignIn,
              onSearch: switch (widget.onSearch) {
                final search? when matches != null => () => search(find ?? ''),
                _ => null,
              },
              onOpen: widget.onOpen,
            ),
          ),
        ),
        Positioned(top: rest, left: 0, right: 0, child: sign),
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
                rows: inTab,
                listDisplay: listDisplay,
                gridDisplay: gridDisplay,
              ),
              lineHeight: line,
              line: line == 0
                  ? null
                  : FiltersOnLine(
                      filter: filter,
                      onOpen: ref
                          .read(libraryFilterOpenProvider.notifier)
                          .showField,
                      onClear: filterChoice.clear,
                      onClearAll: filterChoice.clearAll,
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
      ],
    );
    // the page takes its new width at once and the filters slide over the
    // ground, so the rows are laid out once, not on every frame
    return ColoredBox(
      color: Tokens.ground,
      child: Stack(
        children: [
          Positioned(top: 0, bottom: 0, left: 0, width: width, child: page),
          Positioned(
            top: 0,
            bottom: 0,
            right: 0,
            width: Tokens.filterPanelWidth,
            child: SideFilters(
              open: beside,
              child: _filters.read(
                (inTab,),
                () => LibraryFilters(
                  rows: inTab ?? const [],
                  onDone: ref.read(libraryFilterOpenProvider.notifier).close,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // the top's popovers leave the rows scrolling
  Widget _topScope({required Widget child}) =>
      ScrollThroughPopovers(group: LibraryTop, child: child);
}
