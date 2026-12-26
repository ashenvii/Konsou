import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import '../../app/sync_account.dart';
import '../../components/app_button.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// What Konsou sees of the user's Drive, and Sign out.
class GoogleDriveRow extends ConsumerWidget {
  const GoogleDriveRow({super.key});

  static const text = SettingText(
    'Google Drive',
    description:
        'Konsou only sees its own file there. Signing out leaves your library '
        'here.',
    words: 'account log out privacy cloud',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsRow(
    text: switch (ref.watch(accountEmailProvider).value) {
      // not on a screen others watch
      final email? when ref.watch(switchSettingProvider(streamerModeKey)) ==
          false =>
        SettingText(
          text.name,
          description: 'Signed in as $email. ${text.description}',
          words: text.words,
        ),
      _ => text,
    },
    keys: [
      AppButton(
        label: 'Sign out',
        kind: ButtonKind.secondary,
        onPressed: ref.read(syncAccountProvider.notifier).signOut,
      ),
    ],
  );
}
