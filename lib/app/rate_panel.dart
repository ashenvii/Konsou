import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/floating_panel.dart';
import '../components/star_rating.dart';
import '../design/tokens.dart';
import 'library_providers.dart';
import 'toast_words.dart';

/// The ten stars that set or clear your score for an entry, on a floating
/// panel. Detail's score and the Library's quick panel open it; a pick saves
/// and calls [onPicked].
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
    return FloatingPanel(
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space3),
        child: StarRating(
          value: score,
          labelFor: rateStarLabel,
          clearLabel: clearRatingLabel,
          onChanged: (score) {
            ref.read(entryActionsProvider).rate(entryId, score);
            onPicked();
          },
        ),
      ),
    );
  }
}
