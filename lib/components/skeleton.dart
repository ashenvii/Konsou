import 'dart:math' show cos, pi;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// One shared clock, so every skeleton breathes in step.
class SkeletonClock extends ChangeNotifier {
  SkeletonClock._();

  static final instance = SkeletonClock._();

  final _watch = Stopwatch()..start();
  var _listening = 0;
  var _scheduled = false;

  bool get ticking => _listening > 0;

  /// Where the breath is, from 0 to 1.
  double get phase =>
      (_watch.elapsedMicroseconds % Tokens.skeletonBreath.inMicroseconds) /
      Tokens.skeletonBreath.inMicroseconds;

  @override
  void addListener(VoidCallback listener) {
    super.addListener(listener);
    _listening++;
    _schedule();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    _listening--;
  }

  void _schedule() {
    if (_scheduled || _listening <= 0) return;
    _scheduled = true;
    SchedulerBinding.instance.scheduleFrameCallback((_) {
      _scheduled = false;
      if (_listening <= 0) return;
      notifyListeners();
      _schedule();
    });
  }
}

/// A stand-in block while content loads: a still, rounded shape that
/// breathes, dimming and brightening in step with every other one. It waits
/// [Tokens.skeletonWait] before it fades in, so a quick answer never flashes
/// it. With animations off it shows at once and stays still.
class Skeleton extends StatefulWidget {
  const Skeleton({
    super.key,
    this.width,
    this.height,
    this.radius = Tokens.skeletonRadius,
  });

  final double? width;
  final double? height;

  /// The corner radius; a cover's stand-in is square, like the cover.
  final double radius;

  @override
  State<Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<Skeleton>
    with SingleTickerProviderStateMixin {
  // the wait, then the fade, on one ticker, so no timer is left behind
  late final _show = AnimationController(
    vsync: this,
    duration: Tokens.skeletonWait + Tokens.motionFirstFade,
  );
  late final _fade = CurvedAnimation(
    parent: _show,
    curve: Interval(
      Tokens.skeletonWait.inMicroseconds /
          (Tokens.skeletonWait + Tokens.motionFirstFade).inMicroseconds,
      1,
      curve: Curves.easeOut,
    ),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _show.value = 1;
    } else if (_show.isDismissed) {
      _show.forward();
    }
  }

  @override
  void dispose() {
    _fade.dispose();
    _show.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: widget.width,
      height: widget.height,
      child: RepaintBoundary(
        child: FadeTransition(
          opacity: _fade,
          child: CustomPaint(
            painter: _SkeletonPainter(
              still ? null : SkeletonClock.instance,
              widget.radius,
            ),
          ),
        ),
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter(this.clock, this.radius) : super(repaint: clock);

  final SkeletonClock? clock;
  final double radius;

  final _paint = Paint();

  @override
  void paint(Canvas canvas, Size size) {
    final clock = this.clock;
    // 0 at the top of the breath, 1 at the bottom, eased both ways
    final down = clock == null ? 0.0 : (1 - cos(2 * pi * clock.phase)) / 2;
    _paint.color = Tokens.ink.withValues(
      alpha: Tokens.skeletonAlpha * (1 - (1 - Tokens.skeletonDim) * down),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius)),
      _paint,
    );
  }

  @override
  bool shouldRepaint(_SkeletonPainter oldDelegate) =>
      oldDelegate.clock != clock || oldDelegate.radius != radius;
}
