import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/icon_def.dart';
import 'found_text.dart';
import 'setting_text.dart';

/// One setting: its name with what it does under it, a quiet [value], then
/// its [keys] at the right, and [below] them what the row opened. With
/// [stacks], and on a phone with large text, the value and the keys go on a
/// line of their own.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.text,
    this.icon,
    this.mark,
    this.value,
    this.keys = const [],
    this.below,
    this.stacks,
    this.off = false,
  });

  /// Greyed: it cannot be used here.
  final bool off;

  final SettingText text;

  /// Before the name, for a row that opens a part.
  final IconDef? icon;

  /// Drawn after the name, such as a lamp.
  final Widget? mark;
  final String? value;
  final List<Widget> keys;
  final Widget? below;

  /// Null leaves it to the room there is.
  final bool? stacks;

  /// Whether large text on a phone leaves no room beside a row's name.
  static bool isCrowded(BuildContext context) =>
      MediaQuery.sizeOf(context).width < Tokens.phoneWidth &&
      MediaQuery.textScalerOf(context).scale(1) > _largeText;

  static const _largeText = 1.3;

  @override
  Widget build(BuildContext context) {
    final stacks = this.stacks ?? isCrowded(context);
    final said = value == null
        ? null
        : CapCenteredText(value!, style: AppText.tally(Tokens.inkMuted));
    final hasEnd = said != null || keys.isNotEmpty;
    final end = Wrap(
      spacing: Tokens.space3,
      runSpacing: Tokens.space3,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [?said, ...keys],
    );
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: Tokens.settingsRowHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Tokens.space4,
          vertical: Tokens.space3,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (icon case final icon?) ...[
                  AppIcon(icon, size: Tokens.iconSize, color: Tokens.inkMuted),
                  const SizedBox(width: Tokens.space3),
                ],
                Expanded(child: _words()),
                if (!stacks && hasEnd) ...[
                  const SizedBox(width: Tokens.space4),
                  end,
                ],
              ],
            ),
            if (stacks && hasEnd) ...[
              const SizedBox(height: Tokens.space3),
              end,
            ],
            if (below case final below?) ...[
              const SizedBox(height: Tokens.space3),
              below,
            ],
          ],
        ),
      ),
    );
  }

  Widget _words() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Flexible(
            child: FoundText(
              text.name,
              style: AppText.label(
                off ? Tokens.inkMuted : Tokens.ink,
                bold: true,
              ).wrapped,
            ),
          ),
          if (mark case final mark?) ...[
            const SizedBox(width: Tokens.space2),
            mark,
          ],
        ],
      ),
      if (text.description case final description?) ...[
        const SizedBox(height: Tokens.space1),
        FoundText(description, style: AppText.caption(Tokens.inkMuted).wrapped),
      ],
    ],
  );
}
