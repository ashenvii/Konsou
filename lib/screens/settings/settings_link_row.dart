import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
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
    end: (lit) => AppIcon(
      AppIcons.external,
      size: Tokens.iconSize,
      color: lit ? Tokens.ink : Tokens.inkMuted,
    ),
  );
}
