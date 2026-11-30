import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/find_field.dart';
import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';

/// How many values a filter lists before it gets a find box.
const _findBoxAbove = 8;

/// A filter's values as checked rows, each with how many titles it would
/// show. A list of more than [_findBoxAbove] has a find box over it and
/// scrolls, the picked values first.
class FilterValues extends StatefulWidget {
  const FilterValues({
    super.key,
    required this.field,
    required this.values,
    required this.picked,
    required this.onToggle,
  });

  final FilterField field;
  final List<({String value, int count})> values;
  final Set<String> picked;
  final ValueChanged<String> onToggle;

  @override
  State<FilterValues> createState() => _FilterValuesState();
}

class _FilterValuesState extends State<FilterValues> {
  var _query = '';

  @override
  Widget build(BuildContext context) {
    final values = widget.values;
    final long = values.length > _findBoxAbove;
    final query = _query.trim().toLowerCase();
    final found = [
      for (final value in values)
        if (query.isEmpty || value.value.toLowerCase().contains(query)) value,
    ];
    bool picked(({String value, int count}) value) =>
        widget.picked.contains(value.value);
    // picked first; the rest keep their order, most titles first. Not a sort:
    // past 32 values it does not keep ties in order
    final shown = long
        ? [...found.where(picked), ...found.where((value) => !picked(value))]
        : found;
    final rows = AppMenu(
      panel: false,
      marks: true,
      entries: [
        for (final value in shown)
          MenuEntry(
            label: value.value,
            count: '${value.count}',
            selected: widget.picked.contains(value.value),
            onPressed: () => widget.onToggle(value.value),
          ),
      ],
    );
    if (!long) return rows;
    final name = formatFilterField(widget.field).toLowerCase();
    final example = values.first.value;
    final muted = AppText.tally(Tokens.inkMuted, size: Tokens.text1);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.all(Tokens.space2),
          child: LayoutBuilder(
            builder: (context, constraints) => FindField(
              initial: _query,
              placeholder: 'Find $name, e.g. $example',
              width: constraints.maxWidth,
              closeWhenEmpty: false,
              onChanged: (text) => setState(() => _query = text),
              onClose: () => setState(() => _query = ''),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Tokens.space3,
            0,
            Tokens.space3,
            Tokens.space1,
          ),
          child: OneLineText(
            '${shown.length} of ${values.length}',
            style: muted,
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxHeight: Tokens.controlHeight * 6,
          ),
          child: shown.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Tokens.space3),
                  child: OneLineText(
                    'Nothing matches.',
                    style: AppText.label(Tokens.inkSoft),
                  ),
                )
              : SingleChildScrollView(child: rows),
        ),
      ],
    );
  }
}
