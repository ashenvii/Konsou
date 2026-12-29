import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import '../icons/score_star.dart';
import 'score_tip.dart';

/// The score star on a line of small text, level with the digits after it,
/// which are in the style [beside]: MAL's, or [yours] in garnet. [textScaler]
/// is for a star that nothing else scales: one inside a paragraph grows with
/// it.
class LineStar extends StatelessWidget {
  const LineStar({
    super.key,
    required this.beside,
    this.yours = false,
    this.textScaler = TextScaler.noScaling,
  });

  final TextStyle beside;
  final bool yours;
  final TextScaler textScaler;

  @override
  Widget build(BuildContext context) => Transform.translate(
    // digits stand a little above the middle of their line
    offset: Offset(0, -AppText.capDrop(beside, textScaler: textScaler)),
    child: ScoreTip(
      yours: yours,
      child: ScoreStar(
        size: textScaler.scale(Tokens.text1),
        color: yours ? Tokens.pop : Tokens.star,
      ),
    ),
  );
}
