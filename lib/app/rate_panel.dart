import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/floating_panel.dart';
import '../components/phone_window.dart';
import '../components/star_rating.dart';
import '../components/text_action.dart';
import '../design/tokens.dart';
import 'library_providers.dart';
import 'toast_words.dart';
import '../components/touch_target.dart';

/// The ten stars that set or clear your score for an entry, on a floating
/// panel, with Clear at their end, or under them on a phone, when there was a
/// score as it opened (clicking the same star clears it too). Detail's score
/// and the Library's quick panel open it; a pick saves and calls [onPicked].
class RatePanel extends ConsumerStatefulWidget {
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
  ConsumerState<RatePanel> createState() => _RatePanelState();
}

class _RatePanelState extends ConsumerState<RatePanel> {
  // held for as long as the panel is up: a pick changes the score while it
  // closes, and a panel that changes width is placed again, on the other side
  // of its row when that is where it now fits
  late final bool _clear = widget.score != null;

  @override
  Widget build(BuildContext context) {
    final score = widget.score;
    final phone = isPhone(context);

    void pick(int? score) {
      ref.read(entryActionsProvider).rate(widget.entryId, score);
      widget.onPicked();
    }

    return FloatingPanel(
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space3),
        child: Flex(
          direction: phone ? Axis.vertical : Axis.horizontal,
          mainAxisSize: MainAxisSize.min,
          children: [
            StarRating(
              value: score,
              labelFor: formatRateStarLabel,
              clearLabel: clearRatingLabel,
              onChanged: pick,
            ),
            if (_clear) ...[
              if (!phone) ...[
                const SizedBox(width: Tokens.space2),
                SizedBox(
                  width: 1,
                  height: TouchTarget.keyHeight,
                  child: const ColoredBox(color: Tokens.line),
                ),
                const SizedBox(width: Tokens.space1),
              ],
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
