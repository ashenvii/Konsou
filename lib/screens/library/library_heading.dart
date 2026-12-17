import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/page_frame.dart';
import '../../components/room_between.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'grid_display_panel.dart';
import 'grid_layout.dart';
import 'library_filter_key.dart';
import 'library_find.dart';
import 'library_sort_key.dart';
import 'library_status_switcher.dart';
import 'library_view_key.dart';
import 'lettered_rows.dart';
import 'list_display_panel.dart';

/// The Library's heading row: the status tabs on the left, Find, Sort,
/// Filter and the view key on the right.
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
  // the grid's Display, told how many cards go across now, as the grid lays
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
    final choice = ref.read(libraryGridDisplayChoiceProvider.notifier);
    final display = widget.gridDisplay;
    // the slider's first count is how many fit the first time the panel
    // opens; from then on it never moves with the window
    if (display.count == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => choice.setCount(
          layout.columns.clamp(
            GridDisplay.fewestPerRow,
            GridDisplay.mostPerRow,
          ),
        ),
      );
    }
    return GridDisplayPanel(
      display: display,
      onToggle: choice.toggle,
      onCount: choice.setCount,
      onAuto: choice.setAuto,
      onReset: choice.reset,
      perRow: layout.columns,
    );
  }

  @override
  Widget build(BuildContext context) {
    final sortChoice = ref.read(librarySortChoiceProvider.notifier);
    final listChoice = ref.read(libraryListDisplayChoiceProvider.notifier);
    final list = widget.layout == LibraryLayout.list;
    return Padding(
      padding: PageFrame.top,
      // the keys keep their size; the status title gives way only when
      // they leave it too little; Find opens into what is left between
      // them. On a narrow screen the keys take at most half
      child: RoomBetween(
        gap: Tokens.space2,
        endShare: 0.5,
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
          builder: (context, room) => LibraryFind(room: room.maxWidth),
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
              LibraryViewKey(
                layout: widget.layout,
                onLayout: ref.read(libraryLayoutChoiceProvider.notifier).select,
                display: (context) => list
                    ? ListDisplayPanel(
                        display: widget.listDisplay,
                        onToggle: listChoice.toggle,
                        onRowHeight: listChoice.setRowHeight,
                        onReset: listChoice.reset,
                      )
                    : _gridPanel(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
