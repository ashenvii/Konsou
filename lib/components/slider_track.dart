import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'focus_ring.dart';
import 'nekomimi_peek.dart';

/// What a slider draws: the sunk track of an `AppSwitch`, filled with garnet
/// between its outer handles, and a square knob at each of [thumbs]. One
/// thumb fills from the left end. Places are shares of the travel, 0 to 1. The
/// Nekomimi looks over the handle at [held]. A track whose value is not set,
/// or that is [off], is filled with gray.
class SliderTrack extends StatelessWidget {
  const SliderTrack({
    super.key,
    required this.thumbs,
    this.held,
    this.focused = false,
    this.unset = false,
    this.off = false,
  });

  /// How tall a slider is.
  static const height = Tokens.switchHeight;

  /// The room a handle takes, and so what the travel leaves at the ends.
  static const thumb = Tokens.switchHeight;

  /// Where along a slider [width] wide a pointer at [dx] lands, 0 to 1.
  static double shareAt(double dx, double width) {
    final travel = width - thumb;
    if (travel <= 0) return 0;
    return ((dx - thumb / 2) / travel).clamp(0.0, 1.0);
  }

  final List<double> thumbs;

  /// Which of [thumbs] is held, or null.
  final int? held;
  final bool focused;

  /// The slider lets everything through, as a range of Any does.
  final bool unset;
  final bool off;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    child: LayoutBuilder(
      builder: (context, constraints) {
        final travel = constraints.maxWidth - thumb;
        final from = thumbs.length > 1 ? thumbs.first : 0.0;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: Tokens.wellFill,
            borderRadius: Tokens.wellCorners,
            border: Border.all(
              color: Tokens.checkboxEdge,
              width: Tokens.checkboxRing,
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned(
                left: travel * from,
                width: travel * (thumbs.last - from) + thumb,
                top: 0,
                bottom: 0,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: off || unset ? Tokens.checkboxEdge : Tokens.popFill,
                    borderRadius: Tokens.wellCorners,
                  ),
                ),
              ),
              for (final (i, share) in thumbs.indexed)
                Positioned(
                  left: travel * share,
                  child: NekomimiPeek(
                    up: held == i,
                    child: SizedBox.square(
                      dimension: thumb,
                      child: Center(
                        child: FocusRing(
                          on: focused,
                          corners: Tokens.coverCorners,
                          child: SizedBox.square(
                            dimension: Tokens.switchKnob,
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                color: off ? Tokens.inkMuted : Tokens.onPop,
                                borderRadius: Tokens.coverCorners,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}
