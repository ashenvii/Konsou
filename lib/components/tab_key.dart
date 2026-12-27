import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'menu_chevron.dart';
import 'pressable.dart';
import 'touch_target.dart';

/// One name in a row of them, as a title page's sections and Discover's tabs
/// are: a flat key in soft ink, the wash under the pointer, and the one in view
/// in full ink on the deeper wash a pressed key has, as a menu row in view. One
/// that opens a menu stays washed while the menu is open.
class TabKey extends StatelessWidget {
  const TabKey({
    super.key,
    required this.label,
    required this.selected,
    required this.onPressed,
    this.opensMenu = false,
    this.open = false,
  });

  final String label;
  final bool selected;
  final VoidCallback onPressed;
  final bool opensMenu;

  /// Its menu is showing.
  final bool open;

  @override
  Widget build(BuildContext context) {
    return Pressable(
      label: label,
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
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CapCenteredText(label, style: AppText.label(ink)),
                if (opensMenu) MenuChevron(color: ink, open: open),
              ],
            ),
          ),
        );
      },
    );
  }
}
