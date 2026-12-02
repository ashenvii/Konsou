import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/hairline.dart';
import '../../components/panel_column.dart';
import '../../library/library_filter.dart';
import 'filter_field_control.dart';

/// One filter's panel, as a bar dropdown and a list caption's funnel open
/// it: the field's [control], then Clear and its name.
class FilterFieldPanel extends StatelessWidget {
  const FilterFieldPanel({
    super.key,
    required this.control,
    required this.onClear,
  });

  final FilterFieldControl control;
  final ValueChanged<FilterField> onClear;

  @override
  Widget build(BuildContext context) {
    final field = control.field;
    return PanelColumn(
      children: [
        control,
        const Hairline(),
        AppMenu(
          panel: false,
          entries: [
            MenuEntry(
              label: 'Clear ${formatFilterField(field)}',
              onPressed: () => onClear(field),
            ),
          ],
        ),
      ],
    );
  }
}
