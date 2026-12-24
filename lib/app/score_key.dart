import 'package:flutter/widgets.dart';

import '../components/app_popover.dart';
import '../components/labelled_key.dart';
import '../components/menu_chevron.dart';
import '../components/pressable.dart';
import '../components/score_tip.dart';
import '../design/tokens.dart';
import '../icons/score_star.dart';
import 'rate_panel.dart';

/// Your score for an entry as a key: the star in pop and the number, or Rate
/// with a grey star. A click opens the ten stars under it to set or clear it.
/// On the Detail action row and in the quick panel.
class ScoreKey extends StatelessWidget {
  const ScoreKey({
    super.key,
    required this.entryId,
    required this.score,
    this.enabled = true,
    this.wrapStars,
  });

  final String entryId;
  final int? score;

  /// Off for a title not on the list: there is nothing to score yet.
  final bool enabled;

  /// Put round the ten stars, for a panel whose keys they must hold back.
  final Widget Function(Widget stars)? wrapStars;

  @override
  Widget build(BuildContext context) => AppPopover(
    gap: Tokens.space1,
    builder: (context, handle) => Pressable(
      label: 'Your score',
      onPressed: enabled ? handle.open : null,
      expanded: handle.isOpen,
      builder: (context, state) => LabelledKey(
        mark: ScoreTip(
          yours: true,
          child: ScoreStar(
            size: Tokens.iconSize,
            color: handle.isOpen
                ? Tokens.onPop
                : (score == null ? Tokens.inkMuted : Tokens.pop),
          ),
        ),
        label: score?.toString() ?? 'Rate',
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        on: handle.isOpen,
        enabled: enabled,
        // the arrow the Library's menu keys have, turning as it opens
        trailing: MenuChevron(
          color: handle.isOpen ? Tokens.onPop : Tokens.inkMuted,
          open: handle.isOpen,
          gap: 0,
        ),
      ),
    ),
    popoverBuilder: (context, handle) {
      final stars = RatePanel(
        entryId: entryId,
        score: score,
        onPicked: handle.close,
      );
      return wrapStars?.call(stars) ?? stars;
    },
  );
}
