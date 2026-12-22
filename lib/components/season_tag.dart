import 'package:flutter/widgets.dart';

import '../design/text_styles.dart';
import '../design/tokens.dart';
import 'cap_centered_text.dart';

/// The season a franchise's card stands for, counted among the seasons on
/// your list: a small light block with dark letters, "S2". The one light
/// block on a card, so the season is found at a glance and never taken for a
/// key.
class SeasonTag extends StatelessWidget {
  const SeasonTag(this.season, {super.key});

  final int season;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Season $season',
    excludeSemantics: true,
    child: Container(
      padding: const EdgeInsets.symmetric(
        horizontal: Tokens.space1,
        vertical: Tokens.displayInset,
      ),
      decoration: const BoxDecoration(
        color: Tokens.inkSoft,
        borderRadius: Tokens.coverCorners,
      ),
      child: CapCenteredText(
        'S$season',
        style: AppText.caption(Tokens.ground, bold: true),
      ),
    ),
  );
}
