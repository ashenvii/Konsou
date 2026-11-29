import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/check_row.dart';
import '../../components/pressable.dart';
import '../../components/raised_key.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/library_display.dart';
import '../../library/library_view.dart';
import 'display_group.dart';
import 'display_panel.dart';
import 'ordering_group.dart';
import 'properties_group.dart';

/// The list's Display panel: Properties, Show column names and Row height.
/// The header bar's captions are the list's sort, so Ordering joins only
/// while the column names are off.
class ListDisplayPanel extends StatelessWidget {
  const ListDisplayPanel({
    super.key,
    required this.sort,
    required this.display,
    required this.onOrdering,
    required this.onToggle,
    required this.onColumnNames,
    required this.onRowHeight,
  });

  final LibrarySort sort;
  final ListDisplay display;
  final ValueChanged<SortBy> onOrdering;
  final ValueChanged<TitleProperty> onToggle;
  final VoidCallback onColumnNames;
  final ValueChanged<RowHeight> onRowHeight;

  @override
  Widget build(BuildContext context) {
    return DisplayPanel(
      groups: [
        if (!display.columnNames) OrderingGroup(sort: sort, onPick: onOrdering),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            PropertiesGroup(
              order: listProperties,
              shown: display.shown,
              onToggle: onToggle,
            ),
            CheckRow(
              label: 'Show column names',
              checked: display.columnNames,
              onPressed: onColumnNames,
            ),
          ],
        ),
        DisplayGroup(
          title: 'Row height',
          child: Row(
            children: [
              for (final (index, height) in RowHeight.values.indexed) ...[
                if (index > 0) const SizedBox(width: Tokens.space2),
                Expanded(
                  child: _ChoiceKey(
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

class _ChoiceKey extends StatelessWidget {
  const _ChoiceKey({
    required this.label,
    required this.on,
    required this.onPressed,
  });

  final String label;
  final bool on;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
      selected: on,
      onPressed: onPressed,
      builder: (context, state) => RaisedKey(
        primary: on,
        lit: state.hovered && !on,
        sunk: state.pressed,
        child: SizedBox(
          height: Tokens.controlHeight,
          child: Center(
            child: CapCenteredText(
              label,
              style: AppText.label(on ? Tokens.onPop : Tokens.inkSoft),
            ),
          ),
        ),
      ),
    );
  }
}
