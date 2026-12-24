import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/settings_providers.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// Which Konsou this is.
class VersionRow extends ConsumerWidget {
  const VersionRow({super.key});

  static const text = SettingText(
    'Version',
    description:
        'The anime, their covers and their scores come from MyAnimeList.',
    words: 'update number',
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      SettingsRow(text: text, value: ref.watch(appVersionProvider).value);
}
