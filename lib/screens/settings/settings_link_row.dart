import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../components/word_icon.dart';
import '../../app/providers.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import 'setting_text.dart';
import 'settings_press_row.dart';

/// A row that opens [page] in the browser.
class SettingsLinkRow extends ConsumerWidget {
  const SettingsLinkRow({super.key, required this.text, required this.page});

  final SettingText text;
  final Uri page;

  @override
  Widget build(BuildContext context, WidgetRef ref) => SettingsPressRow(
    text: text,
    onPressed: () => ref.read(openLinkProvider)(page),
    end: (lit) =>
        WordIcon(AppIcons.external, color: lit ? Tokens.ink : Tokens.inkMuted),
  );
}
