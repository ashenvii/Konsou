import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/app_popover.dart';
import '../../components/group_heading.dart';
import '../../components/labelled_key.dart';
import '../../components/one_line_text.dart';
import '../../components/panel_column.dart';
import '../../components/link_row.dart';
import '../../components/pressable.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../components/floating_panel.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import '../../library/filter_presets.dart';
import 'preset_name_editor.dart';

/// The Presets key at the start of the filter bar's presets line, with
/// [chips] after it. It opens the saved presets: a row applies its preset in
/// place of the filters that are on, or takes them off when it is the one
/// on; each row's pencil renames it and its X deletes it, after asking. The
/// preset that is on shows as its lit chip, not on the key (owner,
/// 2026-12-03).
class LibraryPresetsKey extends StatelessWidget {
  const LibraryPresetsKey({
    super.key,
    required this.presets,
    required this.lit,
    required this.onApply,
    required this.onRename,
    required this.onRemove,
    required this.chips,
  });

  final List<FilterPreset> presets;

  /// The chips after the key on the same line, given what opens the list, so
  /// their "+N more" can open it too. They take the rest of the line.
  final Widget Function(VoidCallback openList) chips;

  /// The preset whose filters are the ones on, or null.
  final FilterPreset? lit;
  final ValueChanged<FilterPreset> onApply;
  final void Function(String id, String name) onRename;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      gap: Tokens.space1,
      builder: (context, handle) => Row(
        children: [
          Pressable(
            label: 'Presets',
            expanded: handle.isOpen,
            onPressed: handle.open,
            builder: (context, state) => LabelledKey(
              icon: AppIcons.preset,
              label: 'Presets',
              lit: state.hovered || state.focused,
              sunk: state.pressed,
              on: handle.isOpen,
            ),
          ),
          const SizedBox(width: Tokens.space2),
          Expanded(child: chips(handle.open)),
        ],
      ),
      // focus moves into the panel, so Escape and Tab reach it
      popoverBuilder: (context, handle) => Focus(
        autofocus: true,
        child: _PresetsPanel(
          presets: presets,
          lit: lit,
          onApply: (preset) {
            handle.close();
            onApply(preset);
          },
          onRename: onRename,
          onRemove: onRemove,
        ),
      ),
    );
  }
}

/// What the panel shows: the list, one name being typed, or one delete being
/// asked.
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

class _PresetsPanel extends StatefulWidget {
  const _PresetsPanel({
    required this.presets,
    required this.lit,
    required this.onApply,
    required this.onRename,
    required this.onRemove,
  });

  final List<FilterPreset> presets;
  final FilterPreset? lit;

  /// The key's apply, closing the panel first.
  final ValueChanged<FilterPreset> onApply;
  final void Function(String id, String name) onRename;
  final ValueChanged<String> onRemove;

  @override
  State<_PresetsPanel> createState() => _PresetsPanelState();
}

class _PresetsPanelState extends State<_PresetsPanel> {
  _Mode _mode = const _Listing();

  void _list() => setState(() => _mode = const _Listing());

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: FloatingPanel.widthFor(MediaQuery.textScalerOf(context)),
      child: PanelColumn(
        padding: const EdgeInsets.all(Tokens.space1),
        children: [
          switch (_mode) {
            _Listing() => _listing(),
            _Renaming(:final preset) => Padding(
              padding: const EdgeInsets.all(Tokens.space2),
              child: PresetNameEditor(
                initial: preset.name,
                action: 'Rename',
                taken: {
                  for (final other in widget.presets)
                    if (other.id != preset.id) other.name,
                },
                onDone: (name) {
                  if (name.isNotEmpty) widget.onRename(preset.id, name);
                  _list();
                },
                onCancel: _list,
              ),
            ),
            _Deleting(:final preset) => _asking(preset),
          },
        ],
      ),
    );
  }

  Widget _listing() {
    final presets = widget.presets;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(
            Tokens.space2,
            Tokens.space2,
            Tokens.space2,
            Tokens.space1,
          ),
          child: GroupHeading('Presets'),
        ),
        if (presets.isEmpty)
          Padding(
            padding: const EdgeInsets.all(Tokens.space3),
            child: Text(
              'No presets yet. Set filters, then Save preset in the filter '
              'bar.',
              style: AppText.label(Tokens.inkSoft).wrapped,
            ),
          )
        else
          for (final preset in presets)
            _PresetRow(
              preset: preset,
              on: preset == widget.lit,
              onApply: () => widget.onApply(preset),
              onRename: () => setState(() => _mode = _Renaming(preset)),
              onRemove: () => setState(() => _mode = _Deleting(preset)),
            ),
      ],
    );
  }

  Widget _asking(FilterPreset preset) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Padding(
          padding: const EdgeInsets.all(Tokens.space2),
          child: Text(
            'Delete “${preset.name}”? The filters that are on stay '
            'on.',
            style: AppText.label(Tokens.ink).wrapped,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            Tokens.space2,
            Tokens.space1,
            Tokens.space2,
            Tokens.space2,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextAction(label: 'Keep it', quiet: true, onPressed: _list),
              const SizedBox(width: Tokens.space3),
              AppButton(
                icon: AppIcons.bin,
                label: 'Delete',
                kind: ButtonKind.secondary,
                onPressed: () {
                  widget.onRemove(preset.id);
                  _list();
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// One preset in the panel: its name, a pop mark while it is on, then the
/// pencil and the X.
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
    return Row(
      children: [
        Expanded(
          child: LinkRow(
            label: on ? '${preset.name}, on' : preset.name,
            onPressed: onApply,
            children: (lit) => [
              const SizedBox(width: Tokens.space2),
              Expanded(
                child: OneLineText(
                  preset.name,
                  style: AppText.label(
                    on || lit ? Tokens.ink : Tokens.inkSoft,
                    bold: on,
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
    );
  }
}
