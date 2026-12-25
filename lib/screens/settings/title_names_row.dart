import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../components/choice_key.dart';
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
      keys: [
        for (final language in TitleLanguage.values)
          ChoiceKey(
            // new keys once it is read, so the picked one is just there and
            // does not press itself in
            key: ValueKey((language, picked == null)),
            label: language.label,
            on: language == picked,
            hugs: true,
            onPressed: () =>
                ref.read(titleNamesProvider.notifier).pick(language),
          ),
      ],
    );
  }
}
