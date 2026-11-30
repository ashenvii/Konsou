import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/presence.dart';
import '../../components/scroll_through_popovers.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'library_filter_bar.dart';
import 'library_top.dart';

/// The filter bar, laid over the rows under the heading, so they never move
/// and still scroll under it. A click on them closes it and goes no further.
class LibraryFilterLayer extends ConsumerWidget {
  const LibraryFilterLayer({
    super.key,
    required this.found,
    required this.tab,
    required this.filter,
    required this.fields,
    required this.menusOpen,
    required this.onMenuOpen,
  });

  /// The rows find kept, before the filters; null while loading, when the bar
  /// is not shown.
  final List<LibraryRow>? found;
  final LibraryTab tab;
  final LibraryFilter filter;

  /// The fields the bar offers: those no caption funnel carries.
  final List<FilterField> fields;
  final ValueGetter<int> menusOpen;
  final ValueChanged<bool> onMenuOpen;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rows = found;
    final show = ref.watch(libraryFilterBarOpenProvider) && rows != null;
    final close = ref.read(libraryFilterBarOpenProvider.notifier).close;
    final choice = ref.read(libraryFilterChoiceProvider.notifier);
    return Positioned(
      top: LibraryTop.headingHeight,
      left: 0,
      right: 0,
      // its tap region is off as soon as it closes, so a click while it fades
      // out goes to the rows
      child: TapRegion(
        enabled: show,
        groupId: LibraryFilterBar,
        consumeOutsideTaps: true,
        onTapOutside: (_) {
          // an open dropdown takes the click for itself
          if (menusOpen() == 0) close();
        },
        child: Presence(
          visible: show,
          child: show
              ? ScrollThroughPopovers(
                  group: LibraryFilterBar,
                  onOpen: onMenuOpen,
                  child: LibraryFilterBar(
                    fields: fields,
                    rows: filterRowsByTab(rows, tab),
                    filter: filter,
                    onToggle: choice.toggle,
                    onRange: choice.setRange,
                    onClear: choice.clear,
                    onClearAll: choice.clearAll,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
