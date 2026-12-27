import 'package:flutter/widgets.dart';

import '../../app/open_settings.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import 'setting_text.dart';
import 'settings_parts.dart' show dataPartLabel;
import 'settings_press_row.dart';

/// Goes from Sync to the part that brings lists in and takes them out.
class DataLinkRow extends StatelessWidget {
  const DataLinkRow({super.key});

  static const text = SettingText(
    'Import, copies and delete',
    description: 'Under Your data.',
    words: 'import export backup clear remove',
  );

  @override
  Widget build(BuildContext context) => SettingsPressRow(
    text: text,
    onPressed: () => openSettings(context, dataPartLabel),
    end: (lit) => AppIcon(
      AppIcons.chevronRight,
      size: Tokens.iconSize,
      color: lit ? Tokens.ink : Tokens.inkMuted,
    ),
  );
}
