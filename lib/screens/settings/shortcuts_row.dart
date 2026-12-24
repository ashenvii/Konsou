import 'package:flutter/widgets.dart';

import '../../app/shortcuts.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'found_text.dart';
import 'setting_text.dart';
import 'shortcut_list.dart';

/// Every keyboard shortcut in Settings, by where it works, in two columns. The
/// search leaves the ones it finds.
class ShortcutsRow extends StatelessWidget {
  const ShortcutsRow({super.key});

  static final text = SettingText(
    'Keyboard shortcuts',
    words: [
      'hotkeys',
      for (final shortcut in appShortcuts) _wordsOf(shortcut),
    ].join(' '),
  );

  static String _wordsOf(AppShortcut shortcut) =>
      '${shortcut.name} ${shortcut.keys} ${shortcut.otherKeys ?? ''}';

  // all of them when the search found the list and none of its lines, as
  // "hotkeys" does
  static List<AppShortcut> _find(String typed) {
    final found = [
      for (final shortcut in appShortcuts)
        if (SettingText(_wordsOf(shortcut)).matches(typed)) shortcut,
    ];
    return found.isEmpty ? appShortcuts : found;
  }

  @override
  Widget build(BuildContext context) {
    final shown = _find(SettingsSearch.read(context));
    final lists = [
      for (final place in ShortcutPlace.values)
        if (shown.where((each) => each.place == place).toList()
            case final shortcuts when shortcuts.isNotEmpty)
          ShortcutList(place: place, shortcuts: shortcuts),
    ];
    return Padding(
      padding: const EdgeInsets.all(Tokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          FoundText(text.name, style: AppText.label(Tokens.ink, bold: true)),
          const SizedBox(height: Tokens.space4),
          for (var i = 0; i < lists.length; i += 2) ...[
            if (i > 0) const SizedBox(height: Tokens.space5),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: lists[i]),
                const SizedBox(width: Tokens.space5 + Tokens.space4),
                Expanded(
                  child: i + 1 < lists.length
                      ? lists[i + 1]
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
