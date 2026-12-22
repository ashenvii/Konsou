import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// One row of a group: its [name], a quiet [value], then its [keys] at the
/// right, and [below] them what the row opened. With [stacks], and on a phone
/// with large text, the value and the keys go on a line of their own.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.name,
    this.lead,
    this.value,
    this.keys = const [],
    this.below,
    this.stacks = false,
  });

  final String name;

  /// Drawn before the name, such as a lamp.
  final Widget? lead;
  final String? value;
  final List<Widget> keys;
  final Widget? below;
  final bool stacks;

  /// Whether large text on a phone leaves no room beside a row's name.
  static bool isCrowded(BuildContext context) =>
      MediaQuery.sizeOf(context).width < Tokens.phoneWidth &&
      MediaQuery.textScalerOf(context).scale(1) > _largeText;

  static const _largeText = 1.3;

  @override
  Widget build(BuildContext context) {
    final stacks = this.stacks || isCrowded(context);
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
                if (lead case final lead?) ...[
                  lead,
                  const SizedBox(width: Tokens.space3),
                ],
                Expanded(
                  child: CapCenteredText(
                    name,
                    style: AppText.label(Tokens.ink, bold: true),
                  ),
                ),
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
}
