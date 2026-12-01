import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'motion.dart';

/// [skeleton] while [loading], then [child] fading in over it as it fades
/// out, the way a picture fades in the first time. Something already loaded
/// when it is first built shows at once, so a row scrolled into view never
/// fades.
class SkeletonSwap extends StatelessWidget {
  const SkeletonSwap({
    super.key,
    required this.loading,
    required this.skeleton,
    required this.child,
    this.alignment = Alignment.centerLeft,
  });

  final bool loading;
  final Widget skeleton;
  final Widget child;

  /// Where the two sit while both show.
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    return AnimatedSwitcher(
      duration: chooseMotionDuration(context, Tokens.motionFirstFade),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      layoutBuilder: (current, previous) =>
          Stack(alignment: alignment, children: [...previous, ?current]),
      child: KeyedSubtree(
        key: ValueKey(loading),
        child: loading ? skeleton : child,
      ),
    );
  }
}
