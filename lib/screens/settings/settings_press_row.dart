import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../components/flat_key.dart';
import '../../components/pressable.dart';
import '../../components/row_glide.dart';
import 'setting_text.dart';
import 'settings_row.dart';

/// A setting pressed anywhere along its row, with [end] at the right, drawn
/// knowing whether the pointer is on the row. [toggled] is set for one that
/// is on or off.
class SettingsPressRow extends StatelessWidget {
  const SettingsPressRow({
    super.key,
    required this.text,
    required this.onPressed,
    required this.end,
    this.toggled,
  });

  final SettingText text;
  final VoidCallback onPressed;
  final Widget Function(bool lit) end;
  final bool? toggled;

  @override
  Widget build(BuildContext context) => Pressable(
    toggled: toggled,
    onPressed: onPressed,
    builder: (context, state) => RowGlide(
      on: state.hovered || state.focused,
      child: FlatKey(
        sunk: state.pressed,
        shrink: false,
        corners: Tokens.wellCorners,
        child: SettingsRow(
          text: text,
          keys: [end(state.hovered)],
          stacks: false,
        ),
      ),
    ),
  );
}
