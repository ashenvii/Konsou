import 'package:flutter/widgets.dart';

import '../components/labelled_key.dart';
import '../components/pressable.dart';
import '../design/tokens.dart';
import '../icons/score_star.dart';
import 'toast_words.dart';

/// The key of a title just completed that brings its ten stars out under it,
/// and puts them away: a star with Rate, or Change once there is a score.
class RateToggle extends StatelessWidget {
  const RateToggle({
    super.key,
    required this.score,
    required this.open,
    required this.onToggle,
    this.iconOnly = false,
  });

  final int? score;
  final bool open;
  final ValueChanged<bool> onToggle;

  /// The star alone, where there is no room for the word.
  final bool iconOnly;

  @override
  Widget build(BuildContext context) => Pressable(
    // the word on the key says it, where there is one
    label: iconOnly ? formatRateLabel(score) : null,
    expanded: open,
    onPressed: () => onToggle(!open),
    builder: (context, state) => LabelledKey(
      mark: ScoreStar(
        size: Tokens.iconSize,
        color: open
            ? Tokens.onPop
            : score == null
            ? Tokens.inkMuted
            : Tokens.pop,
      ),
      label: formatRateLabel(score),
      lit: state.hovered || state.focused,
      sunk: state.pressed,
      on: open,
      iconOnly: iconOnly,
    ),
  );
}
