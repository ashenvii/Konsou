import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import 'spring_to.dart';

/// The picture of a switch: a sunk track with a square knob, live green with
/// the knob at the other end when [on]. The row around it takes the tap and
/// says it to a screen reader; [lit] is the pointer on that row.
class AppSwitch extends StatelessWidget {
  const AppSwitch({super.key, required this.on, this.lit = false});

  final bool on;
  final bool lit;

  static const _inset = (Tokens.switchHeight - Tokens.switchKnob) / 2;
  static const _travel = Tokens.switchWidth - Tokens.switchKnob - 2 * _inset;

  @override
  Widget build(BuildContext context) {
    final ring = lit ? Tokens.inkMuted : Tokens.checkboxEdge;
    return SpringTo(
      value: on ? 1 : 0,
      builder: (context, value, _) {
        // the knob may pass its end a little, the colours may not
        final t = value.clamp(0.0, 1.0);
        return Container(
          width: Tokens.switchWidth,
          height: Tokens.switchHeight,
          alignment: Alignment.centerLeft,
          decoration: BoxDecoration(
            color: Color.lerp(Tokens.wellFill, Tokens.liveFill, t),
            borderRadius: Tokens.wellCorners,
          ),
          foregroundDecoration: BoxDecoration(
            borderRadius: Tokens.wellCorners,
            border: Border.all(
              color: Color.lerp(ring, Tokens.liveFill, t)!,
              width: Tokens.checkboxRing,
            ),
          ),
          child: Transform.translate(
            offset: Offset(_inset + _travel * t, 0),
            child: SizedBox.square(
              dimension: Tokens.switchKnob,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Color.lerp(Tokens.inkMuted, Tokens.onLive, t),
                  borderRadius: Tokens.coverCorners,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
