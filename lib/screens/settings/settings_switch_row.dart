import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../components/app_switch.dart';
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
      onPressed: () => ref.read(setting.notifier).set(on: !on),
      end: (lit) => AppSwitch(on: on, lit: lit),
    );
  }
}
