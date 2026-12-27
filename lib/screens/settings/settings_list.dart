import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/flat_key.dart';
import '../../components/pressable.dart';
import '../../components/row_glide.dart';
import '../../components/touch_target.dart';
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

/// The parts of Settings at the page's left: the page's name, the search, then a
/// key for each part that goes to it, the one in view garnet.
class SettingsList extends StatelessWidget {
  const SettingsList({
    super.key,
    required this.items,
    required this.active,
    required this.picked,
    required this.search,
    required this.onPick,
  });

  final List<SettingsListItem> items;

  /// The item whose part is in view, null while the search has the page.
  final int? active;

  /// Whether [active] was pressed, not scrolled to.
  final bool picked;

  /// The search field, over the items.
  final Widget search;
  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: Tokens.settingsListWidth,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // the phone's own heading names the page
        if (!TouchTarget.active) ...[
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: Tokens.space3),
            child: SettingsHeading(),
          ),
          const SizedBox(height: Tokens.space4),
        ],
        search,
        const SizedBox(height: Tokens.space4),
        RowGlideScope(
          corners: Tokens.keyCorners,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (index, item) in items.indexed) ...[
                if (index > 0) const SizedBox(height: Tokens.space1),
                _part(item, index),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _part(SettingsListItem item, int index) {
    final here = index == active;
    return Pressable(
      label: item.says == null ? null : '${item.label}, ${item.says}',
      selected: here,
      onPressed: () => onPick(index),
      builder: (context, state) {
        final ink = here
            ? Tokens.onPop
            : (state.hovered ? Tokens.ink : Tokens.inkMuted);
        return RowGlide(
          on: state.hovered && !here,
          child: FlatKey(
            words: true,
            // the one picked lands, the ones the scroll passes only light up
            on: here && picked,
            main: here && !picked,
            sunk: state.pressed,
            child: ExcludeSemantics(
              excluding: item.says != null,
              child: Container(
                height: Tokens.settingsListItem,
                padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
                child: Row(
                  children: [
                    AppIcon(item.icon, size: Tokens.iconSize, color: ink),
                    const SizedBox(width: Tokens.space3),
                    Expanded(
                      child: CapCenteredText(
                        item.label,
                        style: AppText.label(ink, bold: true),
                      ),
                    ),
                    // the part in view says it in words
                    if (!here) ?item.mark,
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
