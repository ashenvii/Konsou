import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/floating_panel.dart';
import '../components/star_rating.dart';
import '../components/text_action.dart';
import '../design/tokens.dart';
import 'library_providers.dart';
import 'toast_words.dart';

/// The ten stars that set or clear your score for an entry, on a floating
/// panel, with Clear at their end once there is a score (clicking the same
/// star clears it too). Detail's score and the Library's quick panel open
/// it; a pick saves and calls [onPicked].
class RatePanel extends ConsumerWidget {
  const RatePanel({
    super.key,
    required this.entryId,
    required this.score,
    required this.onPicked,
  });

  final String entryId;
  final int? score;
  final VoidCallback onPicked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    void pick(int? score) {
      ref.read(entryActionsProvider).rate(entryId, score);
      onPicked();
    }

    return FloatingPanel(
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space3),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            StarRating(
              value: score,
              labelFor: formatRateStarLabel,
              clearLabel: clearRatingLabel,
              onChanged: pick,
            ),
            if (score != null) ...[
              const SizedBox(width: Tokens.space2),
              const SizedBox(
                width: 1,
                height: Tokens.controlHeight,
                child: ColoredBox(color: Tokens.line),
              ),
              const SizedBox(width: Tokens.space1),
              TextAction(
                label: clearRatingLabel,
                quiet: true,
                onPressed: () => pick(null),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
