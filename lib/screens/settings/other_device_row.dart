import 'package:flutter/widgets.dart';

import 'setting_text.dart';
import 'settings_row.dart';

/// A setting that does nothing on this device, greyed, with the kind of
/// device it is for at its right.
class OtherDeviceRow extends StatelessWidget {
  const OtherDeviceRow.mobile(this.text, {super.key}) : only = 'Mobile only';

  const OtherDeviceRow.desktop(this.text, {super.key}) : only = 'Desktop only';

  final SettingText text;
  final String only;

  @override
  Widget build(BuildContext context) =>
      SettingsRow(text: text, value: only, off: true);
}
