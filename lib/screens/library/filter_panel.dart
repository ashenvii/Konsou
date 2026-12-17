import 'dart:math';

import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered.dart';
import '../../components/cap_centered_text.dart';
import '../../components/floating_panel.dart';
import '../../components/group_heading.dart';
import '../../components/hairline.dart';
import '../../components/link_row.dart';
import '../../components/one_line_text.dart';
import '../../components/pressable.dart';
import '../../components/smooth_scroll.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import '../../library/filter_presets.dart';
import '../../library/library_filter.dart';
import '../../library/library_row.dart';
import 'filter_field_control.dart';
import 'filter_field_panel.dart';
import 'preset_name_editor.dart';

/// What the Filter key opens (DECISIONS "Filter bar round 2", layout C): the presets,
/// then every field as a row reading what is set, a row opening its panel in
/// place under it, one at a time; at the foot how many titles match, Clear
/// all and Save preset. It stays open while filters are set. On a phone
/// ([sheet]) it is a sheet up from the foot whose rows slide in their panel,
/// with Clear all, its name and Done along its head.
class FilterPanel extends StatefulWidget {
  const FilterPanel({
    super.key,
    required this.rows,
    required this.filter,
    required this.presets,
    required this.onToggle,
    required this.onRange,
    required this.onClear,
    required this.onClearAll,
    required this.onApplyPreset,
    required this.onRenamePreset,
    required this.onRemovePreset,
    required this.onSavePreset,
    required this.onDone,
    required this.maxHeight,
    this.sheet = false,
  });

  /// The tab's rows after Find, before the filters.
  final List<LibraryRow> rows;
  final LibraryFilter filter;
  final List<FilterPreset> presets;
  final void Function(FilterField field, String value) onToggle;
  final void Function(FilterField field, FilterRange range) onRange;
  final ValueChanged<FilterField> onClear;
  final VoidCallback onClearAll;

  /// Puts the preset's filters in place of the ones on, or takes them off
  /// when it is the one on.
  final ValueChanged<FilterPreset> onApplyPreset;
  final void Function(String id, String name) onRenamePreset;
  final ValueChanged<String> onRemovePreset;

  /// The filters that are on, saved as a preset under the name given.
  final ValueChanged<String> onSavePreset;

  /// Closes it, as Done on a phone does.
  final VoidCallback onDone;

  /// A sheet up from the foot of a phone, the window's full width.
  final bool sheet;

  /// The most it may take; the presets and fields scroll past it.
  final double maxHeight;

  @override
  State<FilterPanel> createState() => _FilterPanelState();
}

/// What the panel shows besides its rows: one preset's name or one new name
/// being typed, or one delete being asked.
sealed class _Mode {
  const _Mode();
}

class _Listing extends _Mode {
  const _Listing();
}

class _Renaming extends _Mode {
  const _Renaming(this.preset);
  final FilterPreset preset;
}

class _Deleting extends _Mode {
  const _Deleting(this.preset);
  final FilterPreset preset;
}

class _Saving extends _Mode {
  const _Saving();
}

class _FilterPanelState extends State<FilterPanel> {
  // the field whose panel is open under its row, or slid in on a phone
  FilterField? _field;
  _Mode _mode = const _Listing();

  void _list() => setState(() => _mode = const _Listing());

  // a change from outside can leave nothing to save, or the preset being
  // renamed or asked about gone
  @override
  void didUpdateWidget(FilterPanel old) {
    super.didUpdateWidget(old);
    final stale = switch (_mode) {
      _Saving() =>
        widget.filter.isEmpty ||
            findLitPreset(widget.presets, widget.filter) != null,
      _Renaming(:final preset) || _Deleting(:final preset) =>
        !widget.presets.any((each) => each.id == preset.id),
      _Listing() => false,
    };
    if (stale) _mode = const _Listing();
  }

  @override
  Widget build(BuildContext context) {
    final sheet = widget.sheet;
    final field = _field;
    final scroll = SmoothScroll(
      builder: (context, controller) => SingleChildScrollView(
        controller: controller,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: sheet && field != null
              ? [_fieldPanel(field)]
              : [
                  _presets(),
                  const Hairline(),
                  const _Heading('Filters'),
                  for (final each in FilterField.values) ...[
                    _fieldRow(each),
                    if (!sheet && each == field) _fieldPanel(each),
                  ],
                ],
        ),
      ),
    );
    return FloatingPanel(
      child: Container(
        width: sheet
            ? double.infinity
            : FloatingPanel.widthFor(MediaQuery.textScalerOf(context)),
        constraints: BoxConstraints(maxHeight: widget.maxHeight),
        // over the keyboard while a name is typed
        padding: sheet
            ? EdgeInsets.only(
                bottom: max(
                  MediaQuery.viewPaddingOf(context).bottom,
                  MediaQuery.viewInsetsOf(context).bottom,
                ),
              )
            : null,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (sheet) ...[_head(), const Hairline()],
            Flexible(child: scroll),
            const Hairline(),
            _foot(),
          ],
        ),
      ),
    );
  }

  // a phone's head: Clear all, the name, Done; with a field slid in, Back
  // to the rows in Clear all's place
  Widget _head() {
    final field = _field;
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space3,
        vertical: Tokens.space2,
      ),
      // the keys keep their width; the name takes what is between them
      child: Row(
        children: [
          if (field == null)
            TextAction(
              label: 'Clear all',
              quiet: true,
              onPressed: widget.filter.isEmpty ? null : widget.onClearAll,
            )
          else
            _BackKey(onPressed: () => setState(() => _field = null)),
          Expanded(
            child: Center(
              child: CapCenteredText(
                field == null ? 'Filter' : formatFilterField(field),
                style: AppText.label(Tokens.ink, bold: true),
              ),
            ),
          ),
          TextAction(label: 'Done', onPressed: widget.onDone),
        ],
      ),
    );
  }

  Widget _presets() {
    final presets = widget.presets;
    final lit = findLitPreset(presets, widget.filter);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const _Heading('Presets'),
        if (presets.isEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(
              Tokens.space3,
              Tokens.space1,
              Tokens.space3,
              Tokens.space3,
            ),
            child: Text(
              'No presets yet. Set filters, then Save preset.',
              style: AppText.label(Tokens.inkSoft).wrapped,
            ),
          )
        else
          for (final preset in presets)
            switch (_mode) {
              _Renaming(preset: final renaming) when renaming == preset =>
                Padding(
                  padding: const EdgeInsets.all(Tokens.space3),
                  child: PresetNameEditor(
                    initial: preset.name,
                    action: 'Rename',
                    taken: {
                      for (final other in presets)
                        if (other.id != preset.id) other.name,
                    },
                    onDone: (name) {
                      if (name.isNotEmpty) {
                        widget.onRenamePreset(preset.id, name);
                      }
                      _list();
                    },
                    onCancel: _list,
                  ),
                ),
              _ => _PresetRow(
                preset: preset,
                on: preset == lit,
                onApply: () => widget.onApplyPreset(preset),
                onRename: () => setState(() => _mode = _Renaming(preset)),
                onRemove: () => setState(() => _mode = _Deleting(preset)),
              ),
            },
        if (_mode case _Deleting(:final preset)) _asking(preset),
      ],
    );
  }

  Widget _asking(FilterPreset preset) {
    return Padding(
      padding: const EdgeInsets.all(Tokens.space3),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          SizedBox(
            width: double.infinity,
            child: Text(
              'Delete “${preset.name}”? The filters that are on stay on.',
              style: AppText.label(Tokens.ink).wrapped,
            ),
          ),
          const SizedBox(height: Tokens.space3),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: Tokens.space3,
            children: [
              TextAction(label: 'Keep it', quiet: true, onPressed: _list),
              AppButton(
                icon: AppIcons.bin,
                label: 'Delete',
                kind: ButtonKind.secondary,
                onPressed: () {
                  widget.onRemovePreset(preset.id);
                  _list();
                },
              ),
            ],
          ),
        ],
      ),
    );
  }

  // a field's row reads what is set; a click opens its panel under it, or
  // slides it in on a phone, and shuts an open one
  Widget _fieldRow(FilterField field) => _FieldRow(
    name: formatFilterField(field),
    summary: formatFilterSummary(widget.filter, field),
    on: widget.filter.isOn(field),
    open: widget.sheet ? null : _field == field,
    onPressed: () => setState(() => _field = _field == field ? null : field),
  );

  Widget _fieldPanel(FilterField field) => FilterFieldPanel(
    control: FilterFieldControl(
      field: field,
      rows: widget.rows,
      filter: widget.filter,
      onToggle: widget.onToggle,
      onRange: widget.onRange,
    ),
    onClear: widget.onClear,
    inline: true,
  );

  Widget _foot() {
    final filter = widget.filter;
    if (_mode is _Saving) {
      final suggested = suggestPresetName(filter);
      return Padding(
        padding: const EdgeInsets.all(Tokens.space3),
        child: PresetNameEditor(
          initial: suggested,
          action: 'Save',
          fallback: suggested,
          taken: {for (final preset in widget.presets) preset.name},
          onDone: (name) {
            widget.onSavePreset(name);
            _list();
          },
          onCancel: _list,
        ),
      );
    }
    final shown = filterRows(widget.rows, filter).length;
    final can =
        !filter.isEmpty && findLitPreset(widget.presets, filter) == null;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Tokens.space3,
        Tokens.space1,
        Tokens.space1,
        Tokens.space1,
      ),
      // the keys go under the count when they cannot fit beside it, as at a
      // larger text size
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            height: Tokens.controlHeight,
            child: Align(
              alignment: Alignment.centerLeft,
              widthFactor: 1,
              child: CapCenteredText(
                '$shown of ${widget.rows.length}',
                style: AppText.label(Tokens.inkSoft),
              ),
            ),
          ),
          Wrap(
            children: [
              if (!widget.sheet)
                TextAction(
                  label: 'Clear all',
                  quiet: true,
                  onPressed: filter.isEmpty ? null : widget.onClearAll,
                ),
              TextAction(
                label: 'Save preset',
                onPressed: can
                    ? () => setState(() => _mode = const _Saving())
                    : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A field's row: its name, what is set at the end (Any muted, else pop) and
/// a chevron, down while its panel is open under it.
class _FieldRow extends StatelessWidget {
  const _FieldRow({
    required this.name,
    required this.summary,
    required this.on,
    required this.open,
    required this.onPressed,
  });

  final String name;
  final String summary;
  final bool on;

  /// Whether its panel is open under it, or null on a phone, where the row
  /// slides its panel in.
  final bool? open;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    // the words are read once, as the label says them
    return LinkRow(
      label: '$name, $summary',
      expanded: open,
      onPressed: onPressed,
      children: (lit) => [
        const SizedBox(width: Tokens.space3),
        ExcludeSemantics(
          child: CapCenteredText(
            name,
            style: AppText.label(lit ? Tokens.ink : Tokens.inkSoft),
          ),
        ),
        const SizedBox(width: Tokens.space3),
        Expanded(
          child: ExcludeSemantics(
            child: CapCentered(
              style: AppText.label(Tokens.ink),
              child: OneLineText(
                summary,
                align: TextAlign.end,
                style: AppText.label(on ? Tokens.pop : Tokens.inkMuted),
              ),
            ),
          ),
        ),
        const SizedBox(width: Tokens.space2),
        AppIcon(
          open ?? false ? AppIcons.chevronDown : AppIcons.chevronRight,
          size: Tokens.iconSize,
          color: Tokens.inkMuted,
        ),
        const SizedBox(width: Tokens.space3),
      ],
    );
  }
}

/// A group's heading: Presets or Filters.
class _Heading extends StatelessWidget {
  const _Heading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(
      Tokens.space3,
      Tokens.space3,
      Tokens.space3,
      Tokens.space1,
    ),
    child: GroupHeading(text),
  );
}

/// Back to the rows, at the start of a phone sheet's head.
class _BackKey extends StatelessWidget {
  const _BackKey({required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Pressable(
    label: 'Back',
    onPressed: onPressed,
    builder: (context, state) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AppIcon(
          AppIcons.chevronLeft,
          size: Tokens.iconSize,
          color: state.hovered || state.focused ? Tokens.ink : Tokens.pop,
        ),
        CapCenteredText(
          'Filter',
          style: AppText.label(
            state.hovered || state.focused ? Tokens.ink : Tokens.pop,
          ),
        ),
      ],
    ),
  );
}

/// One preset: its name, ticked while it is on, then the pencil and the X.
/// A right click or a long press gives Rename and Delete too.
class _PresetRow extends StatelessWidget {
  const _PresetRow({
    required this.preset,
    required this.on,
    required this.onApply,
    required this.onRename,
    required this.onRemove,
  });

  final FilterPreset preset;
  final bool on;
  final VoidCallback onApply;
  final VoidCallback onRename;
  final VoidCallback onRemove;

  // a small square key: muted ink, ink with a mark under the pointer; the
  // row's own padding takes it to the row's height
  Widget _iconKey(IconDef icon, String label, VoidCallback onPressed) =>
      LinkRow(
        label: label,
        onPressed: onPressed,
        children: (lit) => [
          SizedBox(
            width: Tokens.controlHeight,
            height: Tokens.iconSize,
            child: Center(
              child: AppIcon(
                icon,
                size: Tokens.text2,
                color: lit ? Tokens.ink : Tokens.inkMuted,
              ),
            ),
          ),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      builder: (context, handle) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onSecondaryTapDown: (details) => handle.openAt(details.globalPosition),
        onLongPressStart: (details) => handle.openAt(details.globalPosition),
        child: Row(
          children: [
            Expanded(
              child: LinkRow(
                label: on ? '${preset.name}, on' : preset.name,
                onPressed: onApply,
                children: (lit) => [
                  const SizedBox(width: Tokens.space3),
                  Expanded(
                    child: ExcludeSemantics(
                      child: CapCenteredText(
                        preset.name,
                        style: AppText.label(
                          on || lit ? Tokens.ink : Tokens.inkSoft,
                          bold: on,
                        ),
                      ),
                    ),
                  ),
                  SizedBox.square(
                    dimension: Tokens.iconSize,
                    child: on
                        ? const AppIcon(
                            AppIcons.check,
                            size: Tokens.iconSize,
                            color: Tokens.pop,
                          )
                        : null,
                  ),
                  const SizedBox(width: Tokens.space2),
                ],
              ),
            ),
            _iconKey(AppIcons.pencil, 'Rename ${preset.name}', onRename),
            _iconKey(AppIcons.close, 'Delete ${preset.name}', onRemove),
          ],
        ),
      ),
      // Apple's context menu: the item's own commands, Delete last
      popoverBuilder: (context, handle) => AppMenu(
        entries: [
          MenuEntry(
            label: 'Rename',
            onPressed: () {
              handle.close();
              onRename();
            },
          ),
          MenuEntry(
            label: 'Delete',
            destructive: true,
            hairlineAbove: true,
            onPressed: () {
              handle.close();
              onRemove();
            },
          ),
        ],
      ),
    );
  }
}
