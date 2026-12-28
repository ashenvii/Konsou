import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'key_count.dart';
import 'key_icon.dart';
import 'menu_chevron.dart';
import 'pressable.dart';
import 'flat_key.dart';
import 'touch_target.dart';

/// The look of a text button: the main one, any other, or a red one that
/// deletes.
enum ButtonKind { primary, secondary, danger }

/// The text button in one of the [ButtonKind]s, with an optional leading [icon];
/// can open a menu or show a count.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    this.spoken,
    this.digits = false,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.opensMenu = false,
    this.menuOpen = false,
    this.count,
    this.icon,
    this.corners = Tokens.keyCorners,
  });

  final String label;

  /// What a screen reader says in place of [label].
  final String? spoken;

  /// The [label] is a number: in the digits counts have, one as wide as two.
  final bool digits;
  final VoidCallback? onPressed;
  final ButtonKind kind;

  final bool opensMenu;

  /// The menu it opens is showing, so the chevron points up.
  final bool menuOpen;

  final int? count;

  /// Drawn before the label in the label's ink.
  final IconDef? icon;

  /// Square on a side that joins another key.
  final BorderRadius corners;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    final primary = kind == ButtonKind.primary;
    final ink = !enabled
        ? Tokens.inkMuted
        : switch (kind) {
            ButtonKind.primary => Tokens.onPop,
            ButtonKind.secondary => Tokens.ink,
            ButtonKind.danger => Tokens.red,
          };
    final danger = enabled && kind == ButtonKind.danger;
    return Pressable(
      label: spoken,
      onPressed: onPressed,
      focusColor: primary && enabled ? Tokens.onPop : Tokens.ink,
      builder: (context, state) => FlatKey(
        words: true,
        face: true,
        // red turns to a red face with light words: red on grey is too faint
        tint: danger ? Tokens.red : Tokens.ink,
        main: primary && enabled,
        corners: corners,
        lit: enabled && state.hovered,
        sunk: enabled && state.pressed,
        child: Container(
          height: TouchTarget.keyHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final icon?) KeyIcon(icon, color: ink),
                Flexible(
                  child: ExcludeSemantics(
                    excluding: spoken != null,
                    child: CapCenteredText(
                      digits ? label.padLeft(2) : label,
                      style: digits
                          ? AppText.tally(ink)
                          : AppText.label(
                              danger && (state.hovered || state.pressed)
                                  ? Tokens.redHoverInk
                                  : ink,
                              bold: primary && enabled,
                            ),
                    ),
                  ),
                ),
                if (opensMenu) MenuChevron(color: ink, open: menuOpen),
                if (count != null) ...[
                  const SizedBox(width: Tokens.space2),
                  KeyCount(count!, onAccent: primary && enabled),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
