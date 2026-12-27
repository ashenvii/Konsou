import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'key_count.dart';
import 'pressable.dart';
import 'flat_key.dart';

/// One of a few keys that pick between choices, the picked one garnet:
/// Display's Row height, the Sort menu's two orders, Title names, a phone's
/// search filters.
class ChoiceKey extends StatelessWidget {
  const ChoiceKey({
    super.key,
    required this.label,
    required this.on,
    required this.onPressed,
    this.hugs = false,
  }) : _chip = false,
       icon = null,
       count = 0;

  /// Sized as a filter's chip under a finger, for a row that swipes. With an
  /// [icon] that stands in for its word it opens something, and a [count]
  /// over 0 follows it.
  const ChoiceKey.chip({
    super.key,
    required this.label,
    required this.on,
    required this.onPressed,
    this.icon,
    this.count = 0,
  }) : hugs = true,
       _chip = true;

  final String label;
  final bool on;
  final VoidCallback onPressed;
  final IconDef? icon;
  final int count;

  /// As wide as its label with a margin, where it does not share a row out.
  final bool hugs;
  final bool _chip;

  @override
  Widget build(BuildContext context) {
    final ink = on ? Tokens.onPop : Tokens.ink;
    return Pressable(
      label: label,
      selected: icon == null ? on : null,
      expanded: icon == null ? null : on,
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        face: true,
        words: icon == null,
        on: on,
        lit: state.hovered,
        sunk: state.pressed,
        child: Container(
          height: _chip ? Tokens.chipTouchHeight : Tokens.controlHeight,
          // drawn as wide as it is hit, so the first stands on the page's edge
          constraints: _chip
              ? const BoxConstraints(minWidth: Tokens.touchTarget)
              : null,
          padding: hugs
              ? EdgeInsets.symmetric(
                  horizontal: _chip ? Tokens.space3 : Tokens.space4,
                )
              : null,
          child: Center(
            widthFactor: hugs ? 1 : null,
            child: switch (icon) {
              null => CapCenteredText(
                label,
                style: AppText.label(
                  ink,
                  size: _chip ? Tokens.chipTouchText : Tokens.text2,
                ),
              ),
              final icon => Row(
                mainAxisSize: MainAxisSize.min,
                spacing: Tokens.space2,
                children: [
                  AppIcon(icon, size: Tokens.iconSize, color: ink),
                  // the label says it
                  if (count > 0)
                    ExcludeSemantics(child: KeyCount(count, onAccent: on)),
                ],
              ),
            },
          ),
        ),
      ),
    );
  }
}
