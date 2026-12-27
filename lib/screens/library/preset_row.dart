import 'package:flutter/widgets.dart';

import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered_text.dart';
import '../../components/link_row.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import '../../library/filter_presets.dart';
import '../../components/touch_target.dart';

/// One preset: its name, ticked while it is on, then the pencil and the X.
/// A right click or a long press gives Rename and Delete too.
class PresetRow extends StatelessWidget {
  const PresetRow({
    super.key,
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
            width: TouchTarget.keyHeight,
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
                  const SizedBox(width: Tokens.space4),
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
