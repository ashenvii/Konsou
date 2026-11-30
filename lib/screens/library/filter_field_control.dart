import 'package:flutter/widgets.dart';

import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import 'filter_range.dart';
import 'filter_values.dart';
import 'score_steps.dart';

/// What sets one filter: its values or its range, read off [rows] with the
/// other filters on.
class FilterFieldControl extends StatelessWidget {
  const FilterFieldControl({
    super.key,
    required this.field,
    required this.rows,
    required this.filter,
    required this.onToggle,
    required this.onRange,
  });

  final FilterField field;

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final void Function(FilterField field, String value) onToggle;
  final void Function(FilterField field, FilterRange range) onRange;

  @override
  Widget build(BuildContext context) {
    if (isRangeFilter(field)) {
      return Padding(
        padding: const EdgeInsets.all(Tokens.space2),
        child: field == FilterField.yourScore
            ? ScoreSteps(
                range: filter.rangeOf(field),
                onChanged: (range) => onRange(field, range),
              )
            : FilterRangeControl(
                field: field,
                range: filter.rangeOf(field),
                reach: readFilterReach(rows, field),
                onChanged: (range) => onRange(field, range),
              ),
      );
    }
    final values = countFilterValues(rows, filter, field);
    final picked = filter.pickedIn(field);
    final note = _waitingNote();
    if (values.isEmpty) {
      return note ??
          Padding(
            padding: const EdgeInsets.all(Tokens.space3),
            child: OneLineText(
              'No ${formatFilterField(field).toLowerCase()} saved yet.',
              style: AppText.label(Tokens.inkSoft),
            ),
          );
    }
    final list = FilterValues(
      field: field,
      values: values,
      picked: picked,
      onToggle: (value) => onToggle(field, value),
    );
    if (note == null) return list;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [note, list],
    );
  }

  // Genre and Studio while the trickle is still bringing them in
  Widget? _waitingNote() {
    if (field != FilterField.genre && field != FilterField.studio) return null;
    final facts = countGenreFacts(rows);
    if (facts.saved == facts.linked) return null;
    final name = field == FilterField.genre ? 'Genres' : 'Studios';
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Tokens.space3,
        Tokens.space2,
        Tokens.space3,
        0,
      ),
      child: OneLineText(
        '$name so far for ${facts.saved} of ${facts.linked} titles',
        style: AppText.label(Tokens.inkSoft, size: Tokens.text1),
      ),
    );
  }
}
