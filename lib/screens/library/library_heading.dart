import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/heading_ground.dart';
import '../../components/heading_row.dart';
import '../../components/page_frame.dart';
import '../../components/phone_window.dart';
import '../../components/room_between.dart';
import '../../components/tap_room.dart';
import '../../components/touch_target.dart';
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
  // the same row whichever way a phone is held, so turning it is noticed by
  // the filters, which are a sheet one way and beside the page the other
  final _rowKey = GlobalKey();

  // the cards' Display, told how many cards go across now, as the grid lays
  // them out (Name's letter strip takes its room)
  Widget _gridPanel() {
    final display = widget.gridDisplay;
    final beside = isLettered(widget.sort) ? LetteredRows.stripGutter : 0.0;
    final layout = GridLayout.of(
      context,
      pageWidth: widget.width,
      beside: beside,
      display: display,
    );
    final most = GridLayout.mostFor(
      widget.width - PageFrame.content.horizontal - beside,
      display,
      phone: isPhone(context),
    );
    final choice = ref.read(
      libraryGridDisplayChoiceProvider(
        wide: display.wide,
        onSide: isPhoneOnSide(context),
      ).notifier,
    );
    // the slider's first count is how many fit the first time the panel
    // opens; from then on it never moves with the window
    if (display.count == null) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) =>
            choice.setCount(layout.columns.clamp(display.fewestPerRow, most)),
      );
    }
    return _panel(
      shown: display.shown,
      onToggle: choice.toggle,
      onReset: display.isDefault ? null : choice.reset,
      size: AcrossGroup(
        display: display,
        perRow: layout.columns,
        most: most,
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
        (isUpright(context) || isPhone(context)) &&
        ref.watch(libraryFindChoiceProvider.select((find) => find != null));
    final row = KeyedSubtree(
      key: _rowKey,
      child: _row(
        alone: alone,
        gap: SizedBox(width: TouchTarget.active ? 0 : Tokens.space2),
        choice: sortChoice,
      ),
    );
    final over = TouchTarget.overhang;
    // Find with the row to itself ends on the page's edge
    final overEnd = alone ? 0.0 : over;
    if (HeadingGround.maybeOf(context) case final shared?) {
      return HeadingRow(
        shared: shared,
        alone: alone,
        end: PageFrame.edge - overEnd,
        child: row,
      );
    }
    return Padding(
      // a finger's keys are larger than drawn: they take it from the room
      // round them, so nothing moves and nothing is shrunk
      padding: PageFrame.top - EdgeInsets.fromLTRB(0, over, overEnd, over),
      child: row,
    );
  }

  // the keys keep their size; the status title gives way only when they leave
  // it too little; Find opens into what is left between them. On a narrow
  // screen the keys take at most half
  Widget _row({
    required bool alone,
    required Widget gap,
    required LibrarySortChoice choice,
  }) => RoomBetween(
    // under a finger Find stands as far from Sort as the keys do from each
    // other
    gap: TouchTarget.active ? TouchTarget.overhang : Tokens.space2,
    endShare: 0.5,
    middleRoom: alone ? double.infinity : TouchTarget.keyHeight,
    start: LayoutBuilder(
      builder: (context, room) => FittedBox(
        fit: BoxFit.scaleDown,
        alignment: Alignment.centerLeft,
        child: LibraryStatusSwitcher(
          selected: widget.tab,
          counts: widget.counts,
          onSelect: ref.read(libraryTabChoiceProvider.notifier).select,
          room: room.maxWidth,
        ),
      ),
    ),
    middle: TapRoom.around(
      child: LayoutBuilder(
        builder: (context, room) => LibraryFind(
          room: room.maxWidth,
          width: alone ? room.maxWidth : Tokens.findFieldWidth,
        ),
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
            onPick: choice.pickSort,
            onOrder: choice.pickOrder,
          ),
          gap,
          LibraryFilterKey(rows: widget.rows),
          gap,
          LibraryDisplayKey(
            layout: widget.layout,
            display: (context) =>
                widget.layout.isGrid ? _gridPanel() : _listPanel(),
          ),
        ],
      ),
    ),
  );
}
