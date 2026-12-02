import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/floating_panel.dart';
import '../../components/panel_column.dart';
import '../../components/hairline.dart';
import '../../components/one_line_text.dart';
import '../../components/page_frame.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/filter_presets.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import 'filter_dropdown.dart';
import 'filter_field_control.dart';
import 'preset_name_editor.dart';
import 'library_presets_key.dart';
import 'presets_strip.dart';

/// The bar the Filter key opens over the top of the Library's rows: every
/// field as a labelled dropdown, in both layouts and at every width (a list
/// caption's funnel opens the same filter), under a line of presets with
/// Save preset at its end. At most [mostAcross] go across; a narrow window
/// wraps to more. Clear all is on the line of filters under the heading.
class LibraryFilterBar extends StatelessWidget {
  const LibraryFilterBar({
    super.key,
    required this.rows,
    required this.filter,
    required this.onToggle,
    required this.onRange,
    required this.onClear,
    required this.onSavePreset,
    required this.presets,
    required this.litPreset,
    required this.onApplyPreset,
    required this.onRenamePreset,
    required this.onRemovePreset,
  });

  /// The saved presets, and the one whose filters are the ones on, if any.
  final List<FilterPreset> presets;
  final FilterPreset? litPreset;
  final ValueChanged<FilterPreset> onApplyPreset;
  final void Function(String id, String name) onRenamePreset;
  final ValueChanged<String> onRemovePreset;

  /// The filters that are on, saved as a preset under the name given.
  final ValueChanged<String> onSavePreset;

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final void Function(FilterField field, String value) onToggle;
  final void Function(FilterField field, FilterRange range) onRange;
  final ValueChanged<FilterField> onClear;

  /// The most cells across: 6, so the 11 fields make a line of 6 and one of 5
  /// (owner, 2026-12-02).
  static const mostAcross = 6;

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
    final cells = [for (final field in FilterField.values) _dropdown(field)];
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
            final across = min(
              mostAcross,
              max(
                1,
                ((width + _across) / (FilterDropdown.minWidth + _across))
                    .floor(),
              ),
            );
            final cell = (width - _across * (across - 1)) / across;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                PresetsStrip(
                  presets: presets,
                  lit: litPreset,
                  onApply: onApplyPreset,
                  manage: LibraryPresetsKey(
                    presets: presets,
                    lit: litPreset,
                    onApply: onApplyPreset,
                    onRename: onRenamePreset,
                    onRemove: onRemovePreset,
                  ),
                  save: _SavePreset(filter: filter, onSave: onSavePreset),
                ),
                const SizedBox(height: _down),
                Wrap(
                  spacing: _across,
                  runSpacing: _down,
                  children: [
                    for (final child in cells)
                      SizedBox(width: cell, child: child),
                  ],
                ),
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

/// Save preset, at the end of the presets line: a key that works while a filter is
/// on and opens the name, which starts as what the filters say, in a panel
/// under it.
class _SavePreset extends StatelessWidget {
  const _SavePreset({required this.filter, required this.onSave});

  final LibraryFilter filter;
  final ValueChanged<String> onSave;

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      gap: Tokens.space1,
      builder: (context, handle) => Align(
        alignment: Alignment.centerLeft,
        // a narrow cell and large text shrink its label, never spill it
        child: AppButton(
          icon: AppIcons.preset,
          label: 'Save preset',
          kind: ButtonKind.secondary,
          onPressed: filter.isEmpty ? null : handle.open,
        ),
      ),
      popoverBuilder: (context, handle) => SizedBox(
        width: Tokens.popoverWidth,
        child: PanelColumn(
          padding: const EdgeInsets.all(Tokens.space3),
          children: [
            PresetNameEditor(
              initial: suggestPresetName(filter),
              action: 'Save',
              onDone: (name) {
                onSave(name.isEmpty ? suggestPresetName(filter) : name);
                handle.close();
              },
              onCancel: handle.close,
            ),
          ],
        ),
      ),
    );
  }
}
