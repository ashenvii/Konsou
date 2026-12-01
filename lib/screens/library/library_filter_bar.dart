import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/app_menu.dart';
import '../../components/floating_panel.dart';
import '../../components/panel_column.dart';
import '../../components/hairline.dart';
import '../../components/one_line_text.dart';
import '../../components/page_frame.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/filter_presets.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import 'filter_dropdown.dart';
import 'filter_field_control.dart';
import 'preset_name_editor.dart';

/// The bar the Filter key opens over the top of the Library's rows: every
/// field as a labelled dropdown, in both layouts and at every width (a list
/// caption's funnel opens the same filter), the dropdowns sharing the width
/// and wrapping to more lines in a narrow window, and Clear all once anything
/// is set. Under them, Save preset keeps the filters that are on under a
/// name.
class LibraryFilterBar extends StatelessWidget {
  const LibraryFilterBar({
    super.key,
    required this.rows,
    required this.filter,
    required this.onToggle,
    required this.onRange,
    required this.onClear,
    required this.onClearAll,
    required this.onSavePreset,
  });

  /// The filters that are on, saved as a preset under the name given.
  final ValueChanged<String> onSavePreset;

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final void Function(FilterField field, String value) onToggle;
  final void Function(FilterField field, FilterRange range) onRange;
  final ValueChanged<FilterField> onClear;
  final VoidCallback onClearAll;

  static const _across = Tokens.space2;
  static const _down = Tokens.space3;

  Widget _column(String label, Widget control) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      OneLineText(
        label,
        style: AppText.label(Tokens.inkMuted, bold: true, size: Tokens.text1),
      ),
      const SizedBox(height: Tokens.besideGap),
      control,
    ],
  );

  Widget _dropdown(FilterField field) {
    final name = formatFilterField(field);
    return _column(
      name,
      FilterDropdown(
        label: name,
        summary: formatFilterSummary(filter, field),
        on: filter.isOn(field),
        panel: (context) => FilterFieldPanel(
          control: FilterFieldControl(
            field: field,
            rows: rows,
            filter: filter,
            onToggle: onToggle,
            onRange: onRange,
          ),
          onClear: onClear,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cells = [
      for (final field in FilterField.values) _dropdown(field),
      // its column has no label, but keeps the dropdowns' line
      if (!filter.isEmpty)
        _column(
          '',
          SizedBox(
            height: Tokens.controlHeight,
            child: Align(
              alignment: Alignment.centerLeft,
              child: TextAction(
                label: 'Clear all',
                quiet: true,
                onPressed: onClearAll,
              ),
            ),
          ),
        ),
    ];
    return DecoratedBox(
      // it lies over the rows, so it stands off them as a panel does
      decoration: const BoxDecoration(
        color: Tokens.chassisTop,
        border: Border(bottom: BorderSide(color: Tokens.line)),
        boxShadow: dropShadow,
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          PageFrame.content.left,
          Tokens.space1,
          PageFrame.content.right,
          Tokens.space3,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            // as many across as fit at the narrowest, sharing what is left
            final width = constraints.maxWidth;
            final across = max(
              1,
              ((width + _across) / (FilterDropdown.minWidth + _across)).floor(),
            );
            final cell = (width - _across * (across - 1)) / across;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: _across,
                  runSpacing: _down,
                  children: [
                    for (final child in cells)
                      SizedBox(width: cell, child: child),
                  ],
                ),
                const SizedBox(height: Tokens.space3),
                const Hairline(),
                const SizedBox(height: Tokens.space3),
                _SavePreset(filter: filter, onSave: onSavePreset),
              ],
            );
          },
        ),
      ),
    );
  }
}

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

/// Save preset, under the bar's dropdowns: a key that works while a filter
/// is on, then the name, which starts as what the filters say.
class _SavePreset extends StatefulWidget {
  const _SavePreset({required this.filter, required this.onSave});

  final LibraryFilter filter;
  final ValueChanged<String> onSave;

  @override
  State<_SavePreset> createState() => _SavePresetState();
}

class _SavePresetState extends State<_SavePreset> {
  var _naming = false;

  @override
  void didUpdateWidget(_SavePreset old) {
    super.didUpdateWidget(old);
    // with every filter off there is nothing left to save
    if (widget.filter.isEmpty) _naming = false;
  }

  @override
  Widget build(BuildContext context) {
    final filter = widget.filter;
    if (_naming) {
      return Align(
        alignment: Alignment.centerLeft,
        child: PresetNameEditor(
          initial: suggestPresetName(filter),
          action: 'Save',
          onDone: (name) {
            widget.onSave(name.isEmpty ? suggestPresetName(filter) : name);
            setState(() => _naming = false);
          },
          onCancel: () => setState(() => _naming = false),
        ),
      );
    }
    return Row(
      children: [
        AppButton(
          label: 'Save preset',
          kind: ButtonKind.secondary,
          onPressed: filter.isEmpty
              ? null
              : () => setState(() => _naming = true),
        ),
        if (filter.isEmpty) ...[
          const SizedBox(width: Tokens.space3),
          Flexible(
            child: OneLineText(
              'Set a filter to save it',
              style: AppText.label(Tokens.inkSoft, size: Tokens.text1),
            ),
          ),
        ],
      ],
    );
  }
}
