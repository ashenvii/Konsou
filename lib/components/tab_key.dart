import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'key_icon.dart';
import 'menu_chevron.dart';
import 'pressable.dart';
import 'touch_target.dart';

/// One name in a row of them, as a title page's sections and Discover's tabs
/// are: a flat key in soft ink, the wash under the pointer, and the one in view
/// in full ink on the deeper wash a pressed key has, as a menu row in view. One
/// that opens a menu stays washed while the menu is open. It can carry an
/// [icon] before its name and a [count] after it.
class TabKey extends StatelessWidget {
  const TabKey({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.icon,
    this.count,
    this.opensMenu = false,
    this.open = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final IconDef? icon;
  final String? count;
  final bool opensMenu;

  /// Its menu is showing.
  final bool open;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: count == null ? label : '$label, $count',
      selected: selected,
      expanded: opensMenu ? open : null,
      onPressed: onPressed,
      builder: (context, state) {
        final lit = state.hovered || state.focused || open;
        final ink = selected || lit ? Tokens.ink : Tokens.inkSoft;
        return FlatKey(
          words: true,
          lit: lit || selected,
          litAlpha: selected ? Tokens.flatPressAlpha : Tokens.flatHoverAlpha,
          sunk: state.pressed,
          child: Container(
            height: TouchTarget.keyHeight,
            padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
            // the label says all of it
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (icon case final icon?) KeyIcon(icon, color: ink),
                  CapCenteredText(label, style: AppText.label(ink)),
                  if (count case final count?) ...[
                    const SizedBox(width: Tokens.space2),
                    CapCenteredText(
                      count,
                      style: AppText.tally(Tokens.inkSoft),
                    ),
                  ],
                  if (opensMenu) MenuChevron(color: ink, open: open),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
