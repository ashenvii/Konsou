import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'focus_ring.dart';

/// What a slider draws: a thin track, pop between [fillFrom] and [fillTo],
/// and a square ink thumb edged in pop at each of [thumbs]. Places are
/// shares of the travel, 0 to 1; the travel is the width less a thumb, so a
/// thumb at either end stays inside. An [off] slider is grayed out: the fill
/// and thumb in muted ink, the thumb edged in the track's line.
class SliderTrack extends StatelessWidget {
  const SliderTrack({
    super.key,
    required this.thumbs,
    required this.fillFrom,
    required this.fillTo,
    this.focused = false,
    this.off = false,
  });

  /// How tall a slider is.
  static const height = Tokens.chipHeight;

  /// The thumb's side, and so the room the travel leaves at each end.
  static const thumb = Tokens.space4;

  /// Where along a slider [width] wide a pointer at [dx] lands, 0 to 1.
  static double shareAt(double dx, double width) {
    final travel = width - thumb;
    if (travel <= 0) return 0;
    return ((dx - thumb / 2) / travel).clamp(0.0, 1.0);
  }

  final List<double> thumbs;
  final double fillFrom;
  final double fillTo;
  final bool focused;
  final bool off;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final travel = constraints.maxWidth - thumb;
          final fill = off ? Tokens.inkMuted : Tokens.pop;
          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              Positioned(
                left: thumb / 2,
                right: thumb / 2,
                child: Container(height: Tokens.space1, color: Tokens.line),
              ),
              Positioned(
                left: thumb / 2 + travel * fillFrom,
                width: travel * (fillTo - fillFrom),
                child: Container(height: Tokens.space1, color: fill),
              ),
              for (final share in thumbs)
                Positioned(
                  left: travel * share,
                  child: FocusRing(
                    on: focused,
                    corners: Tokens.keyCorners,
                    child: Container(
                      width: thumb,
                      height: thumb,
                      decoration: BoxDecoration(
                        color: off ? Tokens.inkMuted : Tokens.ink,
                        borderRadius: Tokens.keyCorners,
                        border: Border.all(
                          color: off ? Tokens.line : Tokens.pop,
                          width: Tokens.hoverEdge,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
