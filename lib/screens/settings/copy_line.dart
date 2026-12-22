import 'package:flutter/widgets.dart';

import '../../app/settings_providers.dart';
import '../../components/cap_centered_text.dart';
import '../../components/text_action.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/count_format.dart';
import '../../library/when_format.dart';
import 'settings_row.dart';

/// When [copy] was made: its day, and the time for one made before a large
/// change.
String formatCopyTime(LocalCopy copy, DateTime now, {bool inSentence = false}) {
  final day = formatDay(copy.savedAt, now, inSentence: inSentence);
  return copy.isExtra ? '$day, ${formatClock(copy.savedAt)}' : day;
}

/// One saved copy: when, how many titles it holds, and the way back to it.
class CopyLine extends StatelessWidget {
  const CopyLine({
    super.key,
    required this.copy,
    required this.now,
    required this.onGoBack,
    this.phone = false,
  });

  final LocalCopy copy;
  final DateTime now;
  final VoidCallback? onGoBack;

  /// Puts the count under the day.
  final bool phone;

  @override
  Widget build(BuildContext context) {
    final day = CapCenteredText(
      formatCopyTime(copy, now),
      style: AppText.label(Tokens.ink),
    );
    final titles = CapCenteredText(
      formatCountOf(copy.titles, 'title'),
      style: AppText.tally(Tokens.inkMuted),
    );
    final goBack = TextAction(
      label: phone ? 'Go back' : 'Go back to this',
      quiet: true,
      onPressed: onGoBack,
    );
    final stacked = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        day,
        const SizedBox(height: Tokens.space1),
        titles,
        // large text leaves the key no room beside the day
        if (SettingsRow.isCrowded(context)) goBack,
      ],
    );
    return Padding(
      padding: EdgeInsets.symmetric(
        vertical: phone ? Tokens.space2 : Tokens.space1,
      ),
      child: SettingsRow.isCrowded(context)
          ? stacked
          : Row(
              children: [
                Expanded(child: phone ? stacked : day),
                const SizedBox(width: Tokens.space4),
                if (!phone) ...[titles, const SizedBox(width: Tokens.space2)],
                goBack,
              ],
            ),
    );
  }
}
