import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'count_badge.dart';
import 'menu_chevron.dart';
import 'pressable.dart';
import 'raised_key.dart';

/// Primary or secondary button look.
enum ButtonKind { primary, secondary }

/// The text button, primary or secondary, with an optional leading [icon];
/// can open a menu or show a count.
class AppButton extends StatelessWidget {
  const AppButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = ButtonKind.primary,
    this.opensMenu = false,
    this.menuOpen = false,
    this.count,
    this.icon,
    this.corners = Tokens.keyCorners,
  });

  final String label;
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
        : (primary ? Tokens.onPop : Tokens.ink);
    return Pressable(
      onPressed: onPressed,
      focusColor: primary && enabled ? Tokens.onPop : Tokens.ink,
      builder: (context, state) => RaisedKey(
        primary: primary && enabled,
        corners: corners,
        lit: !primary && enabled && state.hovered,
        sunk: enabled && state.pressed,
        child: Container(
          height: Tokens.controlHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space4),
          child: Center(
            widthFactor: 1,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon case final icon?) ...[
                  AppIcon(icon, size: Tokens.iconSize, color: ink),
                  const SizedBox(width: Tokens.space2),
                ],
                Flexible(
                  child: CapCenteredText(
                    label,
                    style: AppText.label(ink, bold: primary && enabled),
                  ),
                ),
                if (opensMenu) MenuChevron(color: ink, open: menuOpen),
                if (count != null) ...[
                  const SizedBox(width: Tokens.space2),
                  CountBadge(count!, onAccent: primary && enabled),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
