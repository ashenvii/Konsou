import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/icon_def.dart';
import 'cap_centered_text.dart';
import 'raised_key.dart';

/// A raised key with an icon and a word, and what follows the word (a count,
/// an arrow): the Library heading's Sort and Filter keys.
class LabelledKey extends StatelessWidget {
  const LabelledKey({
    super.key,
    required this.icon,
    required this.label,
    required this.lit,
    required this.sunk,
    this.trailing,
    this.corners = Tokens.keyCorners,
  });

  final IconDef icon;
  final String label;
  final bool lit;
  final bool sunk;
  final Widget? trailing;
  final BorderRadius corners;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    return RaisedKey(
      lit: lit,
      sunk: sunk,
      corners: corners,
      child: Container(
        height: Tokens.controlHeight,
        padding: const EdgeInsets.symmetric(horizontal: Tokens.space3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIcon(icon, size: Tokens.iconSize, color: Tokens.ink),
            const SizedBox(width: Tokens.space2),
            CapCenteredText(label, style: AppText.label(Tokens.ink)),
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
