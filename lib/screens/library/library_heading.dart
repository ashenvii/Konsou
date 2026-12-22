import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/page_frame.dart';
import '../../components/room_between.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'display_panel.dart';
import 'grid_layout.dart';
import 'library_display_key.dart';
import 'library_filter_key.dart';
import 'library_find.dart';
import 'library_sort_key.dart';
import 'library_status_switcher.dart';
import 'lettered_rows.dart';

/// The Library's heading row: the status tabs on the left, Find, Sort,
/// Filter and Display on the right.
class LibraryHeading extends ConsumerStatefulWidget {
  const LibraryHeading({
    super.key,
    required this.width,
    required this.tab,
    required this.counts,
    required this.sort,
    required this.layout,
    required this.rows,
    required this.listDisplay,
    required this.gridDisplay,
  });

  /// The page's width, for how many cards the grid's Display says go across.
  final double width;
  final LibraryTab tab;
  final Map<LibraryTab, int>? counts;
  final LibrarySort sort;
  final LibraryLayout layout;

  /// The tab's rows after Find, before the filters, for the Filter key's
  /// panel; null while loading.
  final List<LibraryRow>? rows;
  final ListDisplay listDisplay;
  final GridDisplay gridDisplay;

  @override
  ConsumerState<LibraryHeading> createState() => _LibraryHeadingState();
}

class _LibraryHeadingState extends ConsumerState<LibraryHeading> {
  // the cards' Display, told how many cards go across now, as the grid lays
  // them out (Name's letter strip takes its room)
  Widget _gridPanel() {
    final layout = GridLayout.forWidth(
      widget.width -
          PageFrame.content.horizontal -
          (isLettered(widget.sort) ? LetteredRows.stripGutter : 0),
      textScaler: MediaQuery.textScalerOf(context),
      windowWidth: MediaQuery.sizeOf(context).width,
      display: widget.gridDisplay,
    );
    final display = widget.gridDisplay;
    final choice = ref.read(
      libraryGridDisplayChoiceProvider(wide: display.wide).notifier,
    );
    // the slider's first count is how many fit the first time the panel
    // opens; from then on it never moves with the window
    if (display.count == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => choice.setCount(
          layout.columns.clamp(display.fewestPerRow, display.mostPerRow),
        ),
      );
    }
    return _panel(
      shown: display.shown,
      onToggle: choice.toggle,
      onReset: display.isDefault ? null : choice.reset,
      size: AcrossGroup(
        display: display,
        perRow: layout.columns,
        onCount: choice.setCount,
        onAuto: choice.setAuto,
      ),
    );
  }

  Widget _listPanel() {
    final display = widget.listDisplay;
    final choice = ref.read(libraryListDisplayChoiceProvider.notifier);
    return _panel(
      shown: display.shown,
      onToggle: choice.toggle,
      onReset: display.isDefault ? null : choice.reset,
      size: RowHeightGroup(
        height: display.rowHeight,
        onPick: choice.setRowHeight,
      ),
    );
  }

  Widget _panel({
    required Set<TitleProperty> shown,
    required ValueChanged<TitleProperty> onToggle,
    required VoidCallback? onReset,
    required Widget size,
  }) => DisplayPanel(
    layout: widget.layout,
    onLayout: ref.read(libraryLayoutChoiceProvider.notifier).select,
    shown: shown,
    onToggle: onToggle,
    onReset: onReset,
    size: size,
  );

  @override
  Widget build(BuildContext context) {
    final sortChoice = ref.read(librarySortChoiceProvider.notifier);
    // a phone's row is too short to share: Find takes all of it while open
    final alone =
        MediaQuery.sizeOf(context).width < Tokens.phoneWidth &&
        ref.watch(libraryFindChoiceProvider.select((find) => find != null));
    return Padding(
      padding: PageFrame.top,
      // the keys keep their size; the status title gives way only when
      // they leave it too little; Find opens into what is left between
      // them. On a narrow screen the keys take at most half
      child: RoomBetween(
        gap: Tokens.space2,
        endShare: 0.5,
        middleRoom: alone ? double.infinity : Tokens.controlHeight,
        start: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: LibraryStatusSwitcher(
            selected: widget.tab,
            counts: widget.counts,
            onSelect: ref.read(libraryTabChoiceProvider.notifier).select,
          ),
        ),
        middle: LayoutBuilder(
          builder: (context, room) => LibraryFind(
            room: room.maxWidth,
            width: alone ? room.maxWidth : Tokens.findFieldWidth,
          ),
        ),
        end: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LibrarySortKey(
                sort: widget.sort,
                onPick: sortChoice.pickSort,
                onOrder: sortChoice.pickOrder,
              ),
              const SizedBox(width: Tokens.space2),
              LibraryFilterKey(rows: widget.rows),
              const SizedBox(width: Tokens.space2),
              LibraryDisplayKey(
                layout: widget.layout,
                display: (context) =>
                    widget.layout.isGrid ? _gridPanel() : _listPanel(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
