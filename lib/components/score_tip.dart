import 'package:flutter/widgets.dart';

import 'hover_tip.dart';

/// Says whose score a star stands for when the pointer rests on it: MAL's by
/// default, or [yours].
class ScoreTip extends StatelessWidget {
  const ScoreTip({super.key, this.yours = false, required this.child});

  final bool yours;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      HoverTip(label: yours ? 'Your score' : 'MyAnimeList score', child: child);
}
