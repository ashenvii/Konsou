import 'package:flutter/widgets.dart';

import '../../components/toggle_chip.dart';
import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import 'filter_range.dart';
import 'filter_values.dart';

/// What sets one filter: its handful of values or its range, read off [rows]
/// with the other filters on.
class FilterFieldControl extends StatelessWidget {
  const FilterFieldControl({
    super.key,
    required this.field,
    required this.rows,
    required this.filter,
    required this.onToggle,
    required this.onRange,
    this.offer = libraryOffer,
  });

  final FilterField field;

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final void Function(FilterField field, String value) onToggle;
  final void Function(FilterField field, FilterRange range) onRange;
  final FilterOffer offer;

  @override
  Widget build(BuildContext context) {
    if (isRangeFilter(field)) {
      final range = filter.rangeOf(field);
      final control = FilterRangeControl(
        field: field,
        range: range,
        reach: offer.readReach(rows, field),
        onChanged: (range) => onRange(field, range),
      );
      if (field != FilterField.yourScore) return control;
      return Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          control,
          const SizedBox(height: Tokens.space2),
          ToggleChip(
            label: 'Unrated only',
            on: range.unrated,
            onPressed: () =>
                onRange(field, FilterRange(unrated: !range.unrated)),
          ),
        ],
      );
    }
    final values = offer.listValues(rows, filter, field);
    if (values.isEmpty) {
      return OneLineText(
        'No ${formatFilterField(field).toLowerCase()} saved yet.',
        style: AppText.label(Tokens.inkSoft),
      );
    }
    return FilterValues(
      values: values,
      picked: filter.pickedIn(field),
      most: rows.length,
      onToggle: (value) => onToggle(field, value),
    );
  }
}
