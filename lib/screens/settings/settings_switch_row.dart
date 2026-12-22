import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../components/app_switch.dart';
import '../../components/cap_centered_text.dart';
import '../../components/hover_mark.dart';
import '../../components/pressable.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import 'settings_row.dart';

/// A row that turns the setting under [settingKey] on or off, pressed anywhere
/// along it.
class SettingsSwitchRow extends ConsumerWidget {
  const SettingsSwitchRow({
    super.key,
    required this.name,
    required this.settingKey,
  });

  final String name;
  final String settingKey;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final setting = switchSettingProvider(settingKey);
    final on = ref.watch(setting);
    final style = AppText.label(Tokens.ink, bold: true);
    return Pressable(
      toggled: on,
      onPressed: () => ref.read(setting.notifier).set(on: !on),
      builder: (context, state) => HoverMark(
        on: state.hovered,
        corners: Tokens.wellCorners,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: Tokens.settingsRowHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: Tokens.space4,
            vertical: Tokens.space3,
          ),
          child: Row(
            children: [
              Expanded(
                child: SettingsRow.isCrowded(context)
                    ? Text(name, style: style.wrapped)
                    : CapCenteredText(name, style: style),
              ),
              const SizedBox(width: Tokens.space4),
              AppSwitch(on: on, lit: state.hovered),
            ],
          ),
        ),
      ),
    );
  }
}
