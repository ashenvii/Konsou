import 'package:flutter/widgets.dart';

import '../../components/cap_centered.dart';
import '../../components/cap_centered_text.dart';
import '../../app/shortcuts.dart';
import '../../components/group_heading.dart';
import '../../components/key_cap.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'found_text.dart';
import '../../components/touch_target.dart';

/// [shortcuts] under the name of their [place]: what each does, and its keys at
/// the right.
class ShortcutList extends StatelessWidget {
  const ShortcutList({super.key, required this.place, required this.shortcuts});

  final ShortcutPlace place;
  final List<AppShortcut> shortcuts;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      GroupHeading(place.label),
      const SizedBox(height: Tokens.space1),
      for (final shortcut in shortcuts) _ShortcutLine(shortcut),
    ],
  );
}

class _ShortcutLine extends StatelessWidget {
  const _ShortcutLine(this.shortcut);

  final AppShortcut shortcut;

  @override
  Widget build(BuildContext context) {
    final name = CapCentered(
      style: AppText.label(Tokens.inkSoft),
      child: FoundText(shortcut.name, style: AppText.label(Tokens.inkSoft)),
    );
    final other = shortcut.otherKeys;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: TouchTarget.keyHeight),
      child: Row(
        children: [
          if (other == null) Expanded(child: name) else name,
          const SizedBox(width: Tokens.space3),
          if (other == null)
            KeyCaps(shortcut.keys)
          else
            // the second keys go under the first where there is no room
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.end,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: Tokens.space2,
                runSpacing: Tokens.space2,
                children: [
                  _fitted(shortcut.keys),
                  CapCenteredText(
                    'or',
                    style: AppText.caption(Tokens.inkMuted),
                  ),
                  _fitted(other),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // three keys at large text can be wider than a narrow page leaves them
  Widget _fitted(String keys) =>
      FittedBox(fit: BoxFit.scaleDown, child: KeyCaps(keys));
}
