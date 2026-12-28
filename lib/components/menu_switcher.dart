import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'app_menu.dart';
import 'cap_centered_text.dart';
import 'app_popover.dart';
import 'flat_key.dart';
import 'menu_chevron.dart';
import 'pressable.dart';
import 'touch_target.dart';
import 'word_icon.dart';

/// A word (and an optional count) with a pop chevron that opens an
/// [AppMenu] on a click, never on hover: a menu opens when it is asked for. The Library's status heading and its sort
/// button are both this, so they open, close and light up the same way.
class MenuSwitcher extends StatelessWidget {
  const MenuSwitcher({
    super.key,
    required this.current,
    required this.entries,
    required this.style,
    this.count,
    this.footnote,
    this.gap = Tokens.space1,
  });

  final String current;
  final String? count;
  final List<MenuEntry> entries;
  final String? footnote;
  final TextStyle style;

  /// The space between the word and its menu.
  final double gap;

  /// What it takes beside its words: the room at both ends and the
  /// chevron with its gap.
  static double extraWidthFor(TextScaler textScaler) =>
      3 * Tokens.space2 + WordIcon.sizeFor(textScaler);

  @override
  Widget build(BuildContext context) {
    return AppPopover(
      gap: gap,
      builder: (context, handle) => Pressable(
        onPressed: handle.open,
        expanded: handle.isOpen,
        builder: (context, state) {
          final lit = state.hovered || state.focused || handle.isOpen;
          final content = Container(
            height: TouchTarget.keyHeight,
            padding: EdgeInsets.symmetric(horizontal: Tokens.space2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CapCenteredText(current, style: style),
                if (count != null) ...[
                  const SizedBox(width: Tokens.space2),
                  CapCenteredText(
                    count!,
                    style: style.copyWith(
                      color: lit ? Tokens.inkSoft : Tokens.inkMuted,
                    ),
                  ),
                ],
                MenuChevron(color: Tokens.inkMuted, open: handle.isOpen),
              ],
            ),
          );
          // the key stays washed while its menu is open
          return FlatKey(
            words: true,
            lit: lit,
            sunk: state.pressed,
            child: content,
          );
        },
      ),
      popoverBuilder: (context, handle) => AppMenu(
        entries: [for (final entry in entries) entry.thenRun(handle.close)],
        footnote: footnote,
      ),
    );
  }
}
