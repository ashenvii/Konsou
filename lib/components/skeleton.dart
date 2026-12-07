import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../design/tokens.dart';

/// One shared clock, so every skeleton sweeps in step.
class SkeletonClock extends ChangeNotifier {
  SkeletonClock._();

  static final instance = SkeletonClock._();

  final _watch = Stopwatch()..start();
  var _listening = 0;
  var _scheduled = false;

  bool get ticking => _listening > 0;

  double get phase =>
      (_watch.elapsedMicroseconds % Tokens.skeletonSweep.inMicroseconds) /
      Tokens.skeletonSweep.inMicroseconds;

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

/// A placeholder block that sweeps while content loads.
class Skeleton extends StatelessWidget {
  const Skeleton({super.key, this.width, this.height});

  final double? width;
  final double? height;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return SizedBox(
      width: width,
      height: height,
      child: RepaintBoundary(
        child: CustomPaint(
          painter: _SkeletonPainter(still ? null : SkeletonClock.instance),
        ),
      ),
    );
  }
}

class _SkeletonPainter extends CustomPainter {
  _SkeletonPainter(this.clock) : super(repaint: clock);

  final SkeletonClock? clock;

  static const _bandShare = 1 / 2;

  static final _ground = Paint()..color = Tokens.surface;
  static final _bandColors = [
    Tokens.ink.withValues(alpha: 0),
    Tokens.ink.withValues(alpha: 0.09),
    Tokens.ink.withValues(alpha: 0),
  ];

  // the band's shader is made once for a block's size and the canvas moves
  // under it, so a frame of the sweep allocates nothing
  final _band = Paint();
  Size? _bandFor;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, _ground);
    final clock = this.clock;
    if (clock == null) return;
    final band = size.width * _bandShare;
    if (_bandFor != size) {
      _bandFor = size;
      _band.shader = LinearGradient(colors: _bandColors)
          .createShader(Rect.fromLTWH(0, 0, band, size.height));
    }
    // eases in and out, so it reads as light passing over, not a wipe
    final left =
        -band + (size.width + band) * Curves.easeInOut.transform(clock.phase);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    canvas.translate(left, 0);
    canvas.drawRect(Rect.fromLTWH(0, 0, band, size.height), _band);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SkeletonPainter oldDelegate) =>
      oldDelegate.clock != clock;
}
