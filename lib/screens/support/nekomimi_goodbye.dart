import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../design/tokens.dart';
import '../../components/nekomimi_puppet.dart';

/// The Nekomimi waving from the bottom edge, near the right, after somebody
/// left the Support page. [onGone] is called when he has ducked again, and at
/// once with reduced motion.
class NekomimiGoodbye extends StatefulWidget {
  const NekomimiGoodbye({super.key, required this.onGone});

  final VoidCallback onGone;

  @override
  State<NekomimiGoodbye> createState() => _NekomimiGoodbyeState();
}

class _NekomimiGoodbyeState extends State<NekomimiGoodbye>
    with SingleTickerProviderStateMixin {
  late final _wave = AnimationController(
    vsync: this,
    duration: Tokens.motionGoodbye,
  )..addStatusListener(_ended);
  bool _started = false;

  void _ended(AnimationStatus status) {
    if (status.isCompleted) widget.onGone();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    if (MediaQuery.disableAnimationsOf(context)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) widget.onGone();
      });
    } else {
      _wave.forward();
    }
  }

  @override
  void dispose() {
    _wave.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Align(
      alignment: Alignment.bottomRight,
      child: Padding(
        padding: const EdgeInsets.only(right: Tokens.nekomimiByeRight),
        child: RepaintBoundary(
          child: CustomPaint(
            size: Tokens.nekomimiBye,
            painter: _ByePainter(_wave),
          ),
        ),
      ),
    ),
  );
}

class _ByePainter extends CustomPainter {
  _ByePainter(this.wave) : super(repaint: wave);

  final Animation<double> wave;

  final _cat = NekomimiPuppet(StageClock(), face: NekomimiFace.happy);

  // his grid is this many units wide here, with a margin at the left and top
  static const _grid = 56.0;
  static const _margin = Offset(6, 8);

  // up by this share of the time and down again from the other
  static const _up = 0.18;
  static const _down = 0.82;
  // how far down he starts, as a share of the height
  static const _under = 90 / 84;

  // the paw goes to and fro, this many times one way or the other
  static const _waveFrom = 0.18;
  static const _waveEach = 0.112;
  static const _waves = 6;

  @override
  void paint(Canvas canvas, Size size) {
    final share = wave.value;
    // he is out of sight at both ends
    if (share <= 0 || share >= 1) return;
    final under = share < _up
        ? 1 - Curves.ease.transform(share / _up)
        : share > _down
        ? Curves.ease.transform((share - _down) / (1 - _down))
        : 0.0;
    canvas.clipRect(Offset.zero & size);
    canvas.translate(0, under * _under * size.height);
    canvas.scale(size.width / _grid);
    canvas.translate(_margin.dx, _margin.dy);
    _cat.draw(canvas);

    final at = _wavedAt(share);
    canvas.translate(47 + at.dx, 26 + at.dy);
    canvas.rotate(188 * math.pi / 180);
    canvas.scale(0.5);
    canvas.translate(-13, -12);
    NekomimiPuppet.drawPaw(canvas);
  }

  static Offset _wavedAt(double share) {
    final waved = (share - _waveFrom) / _waveEach;
    if (waved <= 0 || waved >= _waves) return Offset.zero;
    final way = waved % 1;
    final there = Curves.easeInOut.transform(
      waved ~/ 1 % 2 == 0 ? way : 1 - way,
    );
    return Offset.lerp(const Offset(-2, 1), const Offset(3, -4), there)!;
  }

  @override
  bool shouldRepaint(_ByePainter old) => old.wave != wave;
}
