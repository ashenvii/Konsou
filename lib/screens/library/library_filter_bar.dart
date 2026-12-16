import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/labelled_key.dart';
import '../../components/pressable.dart';
import '../../components/app_popover.dart';
import '../../components/floating_panel.dart';
import '../../components/panel_column.dart';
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
import 'filter_field_panel.dart';
import 'preset_name_editor.dart';
import 'library_presets_key.dart';
import 'preset_chips.dart';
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

  // a flat key's padding before its icon and after its word
  static const _hang = Tokens.space3;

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
      // the presets line's flat keys hang their padding into the margin, so
      // their icon and word line up with the dropdowns' edges
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          PageFrame.content.left - _hang,
          Tokens.space1,
          PageFrame.content.right - _hang,
          Tokens.space3,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            PresetsStrip(
              line: LibraryPresetsKey(
                presets: presets,
                lit: litPreset,
                onApply: onApplyPreset,
                onRename: onRenamePreset,
                onRemove: onRemovePreset,
                chips: (openList) => PresetChips(
                  presets: presets,
                  lit: litPreset,
                  onApply: onApplyPreset,
                  onMore: openList,
                ),
              ),
              save: _SavePreset(
                filter: filter,
                saved: litPreset != null,
                taken: {for (final preset in presets) preset.name},
                onSave: onSavePreset,
              ),
            ),
            const SizedBox(height: _down),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: _hang),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // as many across as fit at the narrowest, sharing what is
                  // left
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
                  return Wrap(
                    spacing: _across,
                    runSpacing: _down,
                    children: [
                      for (final child in cells)
                        SizedBox(width: cell, child: child),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Save preset, at the end of the presets line: a key that works while a
/// filter is on that no preset has yet, and opens the name, which starts as
/// what the filters say, in a panel under it.
class _SavePreset extends StatelessWidget {
  const _SavePreset({
    required this.filter,
    required this.saved,
    required this.taken,
    required this.onSave,
  });

  final LibraryFilter filter;

  /// True when a preset already has exactly these filters.
  final bool saved;

  /// The names the presets have.
  final Set<String> taken;
  final ValueChanged<String> onSave;

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      arrow: true,
      builder: (context, handle) {
        final can = !filter.isEmpty && !saved;
        return Pressable(
          label: 'Save preset',
          expanded: handle.isOpen,
          onPressed: can ? handle.open : null,
          // the same flat key as Presets, pop while there is something to
          // save
          builder: (context, state) => LabelledKey(
            icon: AppIcons.preset,
            label: 'Save preset',
            lit: state.hovered || state.focused || handle.isOpen,
            sunk: state.pressed,
            on: can,
            enabled: can,
          ),
        );
      },
      popoverBuilder: (context, handle) {
        final suggested = suggestPresetName(filter);
        return SizedBox(
          width: FloatingPanel.widthFor(MediaQuery.textScalerOf(context)),
          child: PanelColumn(
            padding: const EdgeInsets.all(Tokens.space3),
            children: [
              PresetNameEditor(
                initial: suggested,
                action: 'Save',
                fallback: suggested,
                taken: taken,
                onDone: (name) {
                  onSave(name);
                  handle.close();
                },
                onCancel: handle.close,
              ),
            ],
          ),
        );
      },
    );
  }
}
