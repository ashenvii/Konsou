import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/find_field.dart';
import '../../components/one_line_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';
import '../../components/smooth_scroll.dart';

/// How many values a filter lists before it gets a find box.
const _findBoxAbove = 8;

/// A filter's values as checked rows, in [values]' order, each with how many
/// titles it would show. A list of more than [_findBoxAbove] has a find box over it
/// and scrolls.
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
    // in the order they came, picked or not
    final rows = AppMenu(
      panel: false,
      marks: true,
      entries: [
        for (final value in found)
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
            '${found.length} of ${values.length}',
            style: muted,
          ),
        ),
        ConstrainedBox(
          constraints: const BoxConstraints(
            maxHeight: Tokens.controlHeight * 6,
          ),
          child: found.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(Tokens.space3),
                  child: OneLineText(
                    'Nothing matches.',
                    style: AppText.label(Tokens.inkSoft),
                  ),
                )
              : SmoothScroll(
                  builder: (context, controller) => SingleChildScrollView(
                    controller: controller,
                    child: rows,
                  ),
                ),
        ),
      ],
    );
  }
}
