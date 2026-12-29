import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import 'build_choice_keys.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// Which of a title's names the whole app shows.
class TitleNamesRow extends ConsumerWidget {
  const TitleNamesRow({super.key, this.phone = false});

  final bool phone;

  static const text = SettingText(
    'Title names',
    description: 'A title with no name in that language shows its Romaji one.',
    words: 'language romaji english japanese original',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(titleNamesProvider);
    return SettingsRow(
      text: text,
      stacks: phone ? true : null,
      keys: buildChoiceKeys(
        [
          for (final language in TitleLanguage.values)
            (language, language.label),
        ],
        picked: picked,
        onPick: ref.read(titleNamesProvider.notifier).pick,
      ),
    );
  }
}
