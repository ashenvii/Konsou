import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/hover_mark.dart';
import '../../components/pressable.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/icon_def.dart';
import 'settings_heading.dart';

/// One name in the list of parts, with a [mark] at its right such as the sync
/// lamp and [says] for a screen reader when the mark means something.
typedef SettingsListItem = ({
  String label,
  IconDef icon,
  Widget? mark,
  String? says,
});

/// The parts of Settings at the page's left: the page's name, then a key for
/// each part that goes to it, the one in view marked.
class SettingsList extends StatelessWidget {
  const SettingsList({
    super.key,
    required this.items,
    required this.active,
    required this.onPick,
  });

  final List<SettingsListItem> items;
  final int active;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: Tokens.settingsListWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: Tokens.space3),
          child: SettingsHeading(),
        ),
        const SizedBox(height: Tokens.space4),
        for (final (index, item) in items.indexed) ...[
          if (index > 0) const SizedBox(height: Tokens.space1),
          _part(item, index),
        ],
      ],
    ),
  );

  Widget _part(SettingsListItem item, int index) {
    final here = index == active;
    return Pressable(
      label: item.says == null ? null : '${item.label}, ${item.says}',
      selected: here,
      onPressed: () => onPick(index),
      builder: (context, state) => HoverMark(
        on: state.hovered && !here,
        corners: Tokens.keyCorners,
        child: ExcludeSemantics(
          excluding: item.says != null,
          child: Container(
            height: Tokens.settingsListItem,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
            decoration: BoxDecoration(
              color: here ? Tokens.fieldFill : null,
              borderRadius: Tokens.keyCorners,
            ),
            child: Row(
              children: [
                AppIcon(
                  item.icon,
                  size: Tokens.iconSize,
                  color: here ? Tokens.pop : Tokens.inkMuted,
                ),
                const SizedBox(width: Tokens.space3),
                Expanded(
                  child: CapCenteredText(
                    item.label,
                    style: AppText.label(
                      here || state.hovered ? Tokens.ink : Tokens.inkMuted,
                      bold: true,
                    ),
                  ),
                ),
                ?item.mark,
              ],
            ),
          ),
        ),
      ),
    );
  }
}
