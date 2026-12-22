import 'package:flutter/widgets.dart';

import '../../app/settings_providers.dart';
import '../../design/tokens.dart';
import 'settings_group.dart';
import 'settings_switch_row.dart';

/// The Library's settings: marking earlier seasons and streamer mode.
class LibraryPart extends StatelessWidget {
  const LibraryPart({super.key});

  @override
  Widget build(BuildContext context) => const Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      SettingsGroup(
        note:
            'Finishing a season also marks the ones before it, without '
            'asking. You can undo it.',
        rows: [
          SettingsSwitchRow(
            name: 'Mark earlier seasons for me',
            settingKey: autoMarkEarlierKey,
          ),
        ],
      ),
      SizedBox(height: Tokens.space5),
      SettingsGroup(
        note: 'Hides the cover and synopsis of adult titles.',
        rows: [
          SettingsSwitchRow(name: 'Streamer mode', settingKey: streamerModeKey),
        ],
      ),
    ],
  );
}
