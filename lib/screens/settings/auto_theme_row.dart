import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/appearance_choice.dart';
import '../../components/choice_key.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// What the Auto theme goes by.
class AutoThemeRow extends ConsumerWidget {
  const AutoThemeRow({super.key, this.phone = false});

  final bool phone;

  static const text = SettingText(
    'Auto goes by',
    description: 'The time of day, or what this device is set to.',
    words: 'theme schedule sunset system phone',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final autoBy = ref.watch(
      appearanceChoiceProvider.select((setting) => setting.autoBy),
    );
    return SettingsRow(
      text: text,
      stacks: phone ? true : null,
      keys: [
        for (final (choice, label) in const [
          (AutoBy.time, 'Time'),
          (AutoBy.device, 'This device'),
        ])
          ChoiceKey(
            label: label,
            on: choice == autoBy,
            hugs: true,
            onPressed: () =>
                ref.read(appearanceChoiceProvider.notifier).goBy(choice),
          ),
      ],
    );
  }
}
