import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';
import 'word_icon.dart';
import 'touch_target.dart';

/// A key with an icon and a word, and what follows the word (a count,
/// an arrow): the Library heading's Sort, Filter and Presets keys, and your
/// score on the Detail page, where a [mark] in its own colour stands in for
/// the icon.
class LabelledKey extends StatelessWidget {
  const LabelledKey({
    super.key,
    this.icon,
    this.mark,
    required this.label,
    required this.lit,
    required this.sunk,
    this.on = false,
    this.bare = false,
    this.iconOnly = false,
    this.trailing,
    this.corners = Tokens.keyCorners,
    this.enabled = true,
  }) : assert((icon == null) != (mark == null));

  final IconDef? icon;
  final Widget? mark;
  final String label;
  final bool lit;
  final bool sunk;

  /// Its setting is in use (its panel or menu is open): garnet.
  final bool on;

  /// Nothing drawn at rest, for a key in a bar.
  final bool bare;

  /// The word is left off and only its icon shows, as a toolbar's key does;
  /// [label] still names it for a screen reader and a tip.
  final bool iconOnly;
  final Widget? trailing;
  final BorderRadius corners;

  /// Off while it cannot be used: muted, whatever else it is.
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    final icon = this.icon;
    final ink = !enabled
        ? Tokens.inkMuted
        : on
        ? Tokens.onPop
        : Tokens.ink;
    return FlatKey(
      words: !iconOnly || trailing != null,
      face: !bare,
      on: on,
      lit: lit,
      sunk: sunk,
      corners: corners,
      child: Container(
        height: TouchTarget.keyHeight,
        // a bare icon is a square, as the layout key beside it is
        padding: EdgeInsets.symmetric(
          horizontal: iconOnly && trailing == null
              ? (TouchTarget.keyHeight - Tokens.iconSize) / 2
              : Tokens.space3,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              iconOnly
                  ? AppIcon(icon, size: Tokens.iconSize, color: ink)
                  : WordIcon(icon, color: ink)
            else
              ?mark,
            if (!iconOnly) ...[
              const SizedBox(width: Tokens.space2),
              CapCenteredText(label, style: AppText.label(ink)),
            ],
            if (trailing != null) ...[
              const SizedBox(width: Tokens.space2),
              trailing,
            ],
          ],
        ),
      ),
    );
  }
}
