import 'package:flutter/widgets.dart';

import 'word_icon.dart';
import '../design/tokens.dart';
import '../icons/icon_def.dart';

/// The icon before a key's label, with the gap between them.
class KeyIcon extends StatelessWidget {
  const KeyIcon(this.icon, {super.key, required this.color});

  final IconDef icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: Tokens.space2),
    child: WordIcon(icon, color: color),
  );
}
