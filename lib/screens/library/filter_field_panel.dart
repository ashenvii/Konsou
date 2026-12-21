import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/hairline.dart';
import '../../components/panel_frame.dart';
import '../../design/tokens.dart';
import '../../library/library_filter.dart';
import 'filter_field_control.dart';

/// One filter's panel, as a list caption's funnel opens it and as a field's
/// row in the Filter panel opens it under itself ([inline]): the field's
/// [control], then Clear and its name.
class FilterFieldPanel extends StatelessWidget {
  const FilterFieldPanel({
    super.key,
    required this.control,
    required this.onClear,
    this.inline = false,
  });

  final FilterFieldControl control;
  final ValueChanged<FilterField> onClear;

  /// Inside the Filter panel, under the field's row: set in from its name,
  /// without a panel of its own.
  final bool inline;

  @override
  Widget build(BuildContext context) {
    final field = control.field;
    final children = [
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
    ];
    if (!inline) return PanelFrame(child: PanelScroll(children: children));
    return Padding(
      padding: const EdgeInsets.only(left: Tokens.space3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }
}
