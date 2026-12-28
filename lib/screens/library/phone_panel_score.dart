import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../app/toast_words.dart';
import '../../components/cap_centered_text.dart';
import '../../components/close_only_guard.dart';
import '../../components/star_rating.dart';
import '../../components/text_action.dart';
import '../../components/touch_target.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';

/// Your score in a phone's quick panel: the ten stars in sight, over the whole
/// width, and Clear once there is a score.
class PhonePanelScore extends ConsumerWidget {
  const PhonePanelScore({
    super.key,
    required this.entryId,
    required this.score,
    required this.enabled,
  });

  final String entryId;
  final int? score;

  /// Off for a title not on the list: there is nothing to score yet.
  final bool enabled;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void pick(int? score) =>
        ref.read(entryActionsProvider).rate(entryId, score);
    return CloseOnlyGuard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            // as tall with Clear as without, so nothing under it moves
            height: TouchTarget.keyHeight + 2 * TouchTarget.overhang,
            child: Row(
              children: [
                Expanded(
                  // each star says it to a screen reader
                  child: ExcludeSemantics(
                    child: CapCenteredText(
                      'Your score',
                      style: AppText.label(
                        enabled ? Tokens.ink : Tokens.inkMuted,
                      ),
                    ),
                  ),
                ),
                if (score != null)
                  TextAction(
                    label: clearRatingLabel,
                    quiet: true,
                    onPressed: () => pick(null),
                  ),
              ],
            ),
          ),
          StarRating(
            value: score,
            labelFor: formatRateStarLabel,
            clearLabel: clearRatingLabel,
            spread: true,
            onChanged: enabled ? pick : null,
          ),
        ],
      ),
    );
  }
}
