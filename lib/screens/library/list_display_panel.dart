import 'package:flutter/widgets.dart';

import '../../components/choice_key.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import 'display_group.dart';
import 'display_panel.dart';
import 'properties_group.dart';

/// The list's Display panel: Properties and Row height. The captions are
/// always on; the sort is the Sort key's, and the captions set it too.
class ListDisplayPanel extends StatelessWidget {
  const ListDisplayPanel({
    super.key,
    required this.display,
    required this.onToggle,
    required this.onRowHeight,
    required this.onReset,
  });

  final ListDisplay display;
  final ValueChanged<TitleProperty> onToggle;

  /// Puts this layout's Display back as it starts; Reset shows only while
  /// something is changed.
  final VoidCallback onReset;
  final ValueChanged<RowHeight> onRowHeight;

  @override
  Widget build(BuildContext context) {
    return DisplayPanel(
      onReset: display.isDefault ? null : onReset,
      groups: [
        PropertiesGroup(
          order: listProperties,
          shown: display.shown,
          onToggle: onToggle,
        ),
        DisplayGroup(
          title: 'Row height',
          child: Row(
            children: [
              for (final (index, height) in RowHeight.values.indexed) ...[
                if (index > 0) const SizedBox(width: Tokens.space2),
                Expanded(
                  child: ChoiceKey(
                    label: formatRowHeight(height),
                    on: display.rowHeight == height,
                    onPressed: () => onRowHeight(height),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
