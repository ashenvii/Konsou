import 'package:flutter/widgets.dart';

import '../../components/cap_centered.dart';
import '../../app/shortcuts.dart';
import '../../components/group_heading.dart';
import '../../components/key_cap.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'found_text.dart';

/// The shortcuts of one [place]: what each does, and its keys at the right.
class ShortcutList extends StatelessWidget {
  const ShortcutList({super.key, required this.place});

  final ShortcutPlace place;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      GroupHeading(place.label),
      const SizedBox(height: Tokens.space1),
      for (final shortcut in appShortcuts)
        if (shortcut.place == place)
          SizedBox(
            height: Tokens.controlHeight,
            child: Row(
              children: [
                Expanded(
                  child: CapCentered(
                    style: AppText.label(Tokens.inkSoft),
                    child: FoundText(
                      shortcut.name,
                      style: AppText.label(Tokens.inkSoft),
                    ),
                  ),
                ),
                const SizedBox(width: Tokens.space3),
                KeyCaps(shortcut.keys),
              ],
            ),
          ),
    ],
  );
}
