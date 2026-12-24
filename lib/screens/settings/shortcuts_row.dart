import 'package:flutter/widgets.dart';

import '../../app/shortcuts.dart';
import '../../design/tokens.dart';
import 'setting_text.dart';
import 'shortcut_list.dart';

/// Every keyboard shortcut in Settings, by where it works, in two columns.
class ShortcutsRow extends StatelessWidget {
  const ShortcutsRow({super.key});

  static final text = SettingText(
    'Keyboard shortcuts',
    words: [
      'hotkeys',
      for (final shortcut in appShortcuts)
        '${shortcut.name} ${shortcut.keys} ${shortcut.otherKeys ?? ''}',
    ].join(' '),
  );

  @override
  Widget build(BuildContext context) {
    Widget pair(ShortcutPlace left, ShortcutPlace right) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: ShortcutList(place: left)),
        const SizedBox(width: Tokens.space5 + Tokens.space4),
        Expanded(child: ShortcutList(place: right)),
      ],
    );
    return Padding(
      padding: const EdgeInsets.all(Tokens.space4),
      child: Column(
        children: [
          pair(ShortcutPlace.anywhere, ShortcutPlace.tabs),
          const SizedBox(height: Tokens.space5),
          pair(ShortcutPlace.title, ShortcutPlace.library),
        ],
      ),
    );
  }
}
