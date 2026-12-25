import 'package:flutter/widgets.dart';

import '../../components/panel_frame.dart';
import '../../components/panel_head.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';
import 'filter_field_control.dart';

/// One filter's panel, as a list caption's funnel opens it: its name and
/// Clear, then the field's [control].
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
    return PanelFrame(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          PanelHead(
            title: formatFilterField(field),
            action: 'Clear',
            onAction: control.filter.isOn(field) ? () => onClear(field) : null,
          ),
          Flexible(
            child: PanelScroll(
              padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
              children: [
                // inside the row, so a tap just past a slider still finds it
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: Tokens.space3),
                  child: control,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
