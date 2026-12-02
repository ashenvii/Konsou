import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import '../../library/library_view.dart';
import 'caption_funnel.dart';
import 'filter_field_control.dart';
import 'filter_field_panel.dart';
import 'lettered_rows.dart';
import 'library_list_header.dart';
import 'list_columns.dart';

/// List view's caption bar, with a funnel on each column that can be
/// filtered; a funnel opens that column's values in a panel.
class LibraryCaptions extends ConsumerWidget {
  const LibraryCaptions({
    super.key,
    required this.lead,
    required this.sort,
    required this.columns,
    required this.tab,
    required this.filter,
    required this.found,
  });

  /// Over the checkbox and cover: the folded title once the page scrolls.
  final Widget? lead;
  final LibrarySort sort;
  final ListColumns columns;
  final LibraryTab tab;
  final LibraryFilter filter;

  /// The rows find kept, before the filters; null while loading.
  final List<LibraryRow>? found;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filterChoice = ref.read(libraryFilterChoiceProvider.notifier);
    return LibraryListHeader(
      shown: sort,
      onPick: ref.read(librarySortChoiceProvider.notifier).pickSort,
      columns: columns,
      // Name's letter strip takes its room; every other sort gives it back
      endInset: isLettered(sort) ? LetteredRows.stripGutter : 0,
      showStatus: tab == LibraryTab.all,
      lead: lead,
      funnel: (property, {required shown}) {
        final field = captionFilter(property);
        final rows = found;
        if (field == null || rows == null) return null;
        return CaptionFunnel(
          name: formatFilterField(field),
          on: filter.isOn(field),
          shown: shown,
          panel: (context) => FilterFieldPanel(
            control: FilterFieldControl(
              field: field,
              rows: filterRowsByTab(rows, tab),
              filter: filter,
              onToggle: filterChoice.toggle,
              onRange: filterChoice.setRange,
            ),
            onClear: filterChoice.clear,
          ),
        );
      },
    );
  }
}
