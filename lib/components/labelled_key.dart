import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'flat_key.dart';

/// A flat tool with an icon and a word, and what follows the word (a count,
/// an arrow): the Library heading's Sort, Filter and Presets keys.
class LabelledKey extends StatelessWidget {
  const LabelledKey({
    super.key,
    required this.icon,
    required this.label,
    required this.lit,
    required this.sunk,
    this.on = false,
    this.trailing,
    this.corners = Tokens.keyCorners,
  });

  final IconDef icon;
  final String label;
  final bool lit;
  final bool sunk;

  /// Its setting is in use (the filter bar shows, a menu is open): garnet.
  final bool on;
  final Widget? trailing;
  final BorderRadius corners;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    final ink = on ? Tokens.pop : (lit || sunk ? Tokens.ink : Tokens.inkSoft);
    return FlatKey(
      lit: lit,
      sunk: sunk,
      corners: corners,
      child: Container(
        height: Tokens.controlHeight,
        padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: Tokens.iconSize, color: ink),
            const SizedBox(width: Tokens.space2),
            CapCenteredText(label, style: AppText.label(ink)),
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
