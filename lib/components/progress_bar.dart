import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'motion.dart';

/// How far along a title is, as a thin bar that slides to a new [share], 0 to
/// 1. It is garnet for what is being watched and gray when [quiet], for what
/// is set aside. The words beside it say the count to a screen reader.
class ProgressBar extends StatelessWidget {
  const ProgressBar(this.share, {super.key, this.quiet = false});

  final double share;
  final bool quiet;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: Tokens.progressHeight,
    child: DecoratedBox(
      decoration: BoxDecoration(
        color: Tokens.ink.withValues(alpha: Tokens.progressBedAlpha),
        borderRadius: Tokens.coverCorners,
      ),
      child: AnimatedFractionallySizedBox(
        duration: chooseMotionDuration(context, Tokens.motionSlide),
        curve: Curves.easeOut,
        alignment: Alignment.centerLeft,
        widthFactor: share.clamp(0.0, 1.0),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: quiet ? Tokens.inkMuted : Tokens.pop,
            borderRadius: Tokens.coverCorners,
          ),
        ),
      ),
    ),
  );
}
