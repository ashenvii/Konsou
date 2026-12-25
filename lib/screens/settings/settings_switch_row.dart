import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../components/app_switch.dart';
import '../../design/tokens.dart';
import 'setting_text.dart';
import 'settings_press_row.dart';

/// A row that turns the setting under [settingKey] on or off.
class SettingsSwitchRow extends ConsumerWidget {
  const SettingsSwitchRow({
    super.key,
    required this.text,
    required this.settingKey,
  });

  final SettingText text;
  final String settingKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setting = switchSettingProvider(settingKey);
    final on = ref.watch(setting);
    return SettingsPressRow(
      text: text,
      toggled: on,
      onPressed: on == null
          ? null
          : () => ref.read(setting.notifier).set(on: !on),
      // nothing until it is read, so it never slides over from the wrong side
      end: (lit) => on == null
          ? const SizedBox(
              width: Tokens.switchWidth,
              height: Tokens.switchHeight,
            )
          : AppSwitch(on: on, lit: lit),
    );
  }
}
