import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// The console's small round light: lit in [lit], off when null,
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
    // painted and not built, on a layer of its own: a title page stands under
    // this for as long as it is open, and would be drawn whole on every frame
    return RepaintBoundary(
      child: CustomPaint(
        painter: _RingPainter(_grow, widget.color),
        child: widget.child,
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const _RingPainter(this.grow, this.color) : super(repaint: grow);

  final Animation<double> grow;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = grow.value;
    final scale = 0.6 + (Tokens.lampPulseReach - 0.6) * t;
    canvas.drawCircle(
      size.center(Offset.zero),
      (size.shortestSide - Tokens.lampRing) / 2 * scale,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = Tokens.lampRing * scale
        ..color = color.withValues(alpha: 0.7 * (1 - t)),
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.grow != grow || old.color != color;
}
