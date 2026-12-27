import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/appearance_choice.dart';
import '../../components/choice_key.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// Which colors the app is in.
class ThemeRow extends ConsumerWidget {
  const ThemeRow({super.key, this.phone = false});

  final bool phone;

  static const text = SettingText(
    'Theme',
    description: 'Auto changes between the two by itself.',
    words: 'dark white light black night day mode colour color auto',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final picked = ref.watch(
      appearanceChoiceProvider.select((setting) => setting.picked),
    );
    return SettingsRow(
      text: text,
      stacks: phone ? true : null,
      keys: [
        for (final (choice, label) in const [
          (Appearance.dark, 'Dark'),
          (Appearance.white, 'White'),
          (Appearance.auto, 'Auto'),
        ])
          ChoiceKey(
            label: label,
            on: choice == picked,
            hugs: true,
            onPressed: () =>
                ref.read(appearanceChoiceProvider.notifier).pick(choice),
          ),
      ],
    );
  }
}
