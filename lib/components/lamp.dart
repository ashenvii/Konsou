import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// The console's small round light: lit in [lit] with a glow, off when null,
/// or an empty ring while [waiting] on something. A [pulse] lamp breathes: a
/// ring grows out of it and fades, once per [Tokens.lampPulse], for something
/// that is live right now; with less motion asked for it stays lit and still.
/// Never alone: a word or count beside it says what it means.
class Lamp extends StatelessWidget {
  const Lamp({super.key, this.lit, this.waiting = false, this.pulse = false});

  final Color? lit;
  final bool waiting;
  final bool pulse;

  @override
  Widget build(BuildContext context) {
    final lit = this.lit;
    final lamp = SizedBox.square(
      dimension: Tokens.lampSize,
      child: DecoratedBox(
        decoration: waiting
            ? BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: Tokens.inkMuted,
                  width: Tokens.lampRing,
                ),
              )
            : BoxDecoration(
                shape: BoxShape.circle,
                color: lit ?? Tokens.lampOff,
                boxShadow: lit == null
                    ? null
                    : [
                        BoxShadow(
                          color: lit.withValues(alpha: 0.6),
                          blurRadius: Tokens.lampGlow,
                        ),
                      ],
              ),
      ),
    );
    if (!pulse ||
        lit == null ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return lamp;
    }
    return _Pulse(color: lit, child: lamp);
  }
}

class _Pulse extends StatefulWidget {
  const _Pulse({required this.color, required this.child});

  final Color color;
  final Widget child;

  @override
  State<_Pulse> createState() => _PulseState();
}

class _PulseState extends State<_Pulse> with SingleTickerProviderStateMixin {
  late final _breath = AnimationController(
    vsync: this,
    duration: Tokens.lampPulse,
  )..repeat();

  // the ring leaves fast and slows as it fades, as a ripple does
  late final _grow = CurvedAnimation(
    parent: _breath,
    curve: const Interval(0, 0.7, curve: Curves.easeOutCubic),
  );

  @override
  void dispose() {
    _grow.dispose();
    _breath.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        AnimatedBuilder(
          animation: _grow,
          builder: (context, child) {
            final t = _grow.value;
            // the fade is in the ring's own colour, so no layer is made
            return Transform.scale(
              scale: 0.6 + (Tokens.lampPulseReach - 0.6) * t,
              child: SizedBox.square(
                dimension: Tokens.lampSize,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.color.withValues(alpha: 0.7 * (1 - t)),
                      width: Tokens.lampRing,
                    ),
                  ),
                ),
              ),
            );
          },
        ),
        widget.child,
      ],
    );
  }
}
