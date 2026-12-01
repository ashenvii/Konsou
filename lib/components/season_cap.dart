import 'package:flutter/widgets.dart';

import 'key_cap.dart';

/// The key cap in front of a franchise's count, "s2": the season the card
/// stands for, counted among the seasons on your list. Lower case, since a
/// capital S reads as a 5 in the mono face, and edged so it reads as a badge
/// (owner, 2026-12-02).
class SeasonCap extends StatelessWidget {
  const SeasonCap(this.season, {super.key});

  final int season;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Season $season',
    excludeSemantics: true,
    child: KeyCaps('s$season', edged: true),
  );
}
