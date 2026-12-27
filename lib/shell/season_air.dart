import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../design/timings.dart';
import '../design/tokens.dart';
import 'scene_shapes.dart';
import 'season_tones.dart';

/// The same number from 0 to 1 for the same [n], every time.
double readLuck(double n) {
  final value = sin(n * 127.1) * 43758.5;
  return value - value.floor();
}

// rounded like a petal: pointed at one corner, nearly so at the next
final _petal = Path()
  ..addRRect(
    RRect.fromLTRBAndCorners(
      -4.5,
      -4.5,
      4.5,
      4.5,
      topLeft: const Radius.circular(7.2),
      bottomRight: const Radius.circular(7.2),
      bottomLeft: const Radius.circular(1.8),
    ),
  );
final _leaf = mapleLeaf.transform(Matrix4.diagonal3Values(7, 7, 1).storage);

TweenSequence<double> _steps(List<(double, double)> steps) => TweenSequence([
  for (final (from, to) in steps)
    TweenSequenceItem(
      tween: Tween(begin: from, end: to),
      weight: 1,
    ),
]);

final _sway = _steps(const [(0, 26), (26, -8), (-8, 34), (34, 0)]);
// a firefly glows twice on its way
final _glow = _steps(const [
  (0, 0.9),
  (0.9, 0.15),
  (0.15, 0.9),
  (0.9, 0.15),
  (0.15, 0),
]);

/// Draws what the air of [season] carries through [room] at [seconds]:
/// [pieces] petals, leaves or flakes on their way down, or fireflies that stay
/// about where they are. A piece starts [over] the top edge and ends as far
/// under the foot, after [slowest] seconds at the least. [inFrame] is the bar's
/// air, whose colors follow the palette; the night keeps its own.
void drawAir(
  Canvas canvas,
  SceneSeason season,
  Size room,
  double seconds, {
  required int pieces,
  double scale = 1,
  double over = 40,
  double slowest = 9,
  bool inFrame = false,
}) {
  final firefly = inFrame ? Tokens.frameFirefly : Tokens.airFirefly;
  final paint = Paint();
  for (var i = 0; i < pieces; i++) {
    final time = slowest + readLuck(i + 11) * 8;
    final way = (seconds + readLuck(i + 13) * 16) / time % 1;
    final size = (0.6 + readLuck(i + 8) * 0.8) * scale;
    final left = readLuck(i + 3) * room.width * 0.9;
    final drift =
        _sway.transform(way) * scale +
        (60 + readLuck(i + 5) * 120) * way * size;
    if (season == SceneSeason.summer) {
      final alpha = _glow.transform(way);
      final at = Offset(
        left + drift,
        room.height * (0.35 + readLuck(i + 15) * 0.5) +
            (readLuck(i + 20) - 0.5) * 60 * way * scale,
      );
      canvas
        ..drawCircle(
          at,
          7 * size,
          paint..color = firefly.withValues(alpha: alpha * 0.22),
        )
        ..drawCircle(
          at,
          2.6 * size,
          paint..color = firefly.withValues(alpha: alpha),
        );
      continue;
    }
    // a small one ends its way over the foot, so it fades there
    final alpha = 0.75 * min(1, (1 - way) / 0.12);
    final (shape, tone) = switch (season) {
      SceneSeason.winter => (null, inFrame ? Tokens.frameSnow : Tokens.airSnow),
      SceneSeason.fall => (
        _leaf,
        (inFrame ? Tokens.frameLeafFall : Tokens.nightLeafFall)[i % 3],
      ),
      _ => (_petal, inFrame ? Tokens.framePetal : Tokens.nightPetal),
    };
    paint.color = tone.withValues(alpha: alpha);
    drawAt(
      canvas,
      left + 4.5 * scale + drift,
      4.5 * scale + (-over + (room.height + 2 * over) * way) * size / scale,
      turn: 560 * way,
      scale: size,
      () => shape == null
          ? canvas.drawCircle(Offset.zero, 3, paint)
          : canvas.drawPath(shape, paint),
    );
  }
}

/// What falls slowly through the bar's picture and a phone's heading. It stops
/// while the app is not in front or this is not on screen, and with animations
/// off there is none.
class SeasonAir extends StatefulWidget {
  const SeasonAir({super.key, required this.season});

  final SceneSeason season;

  @override
  State<SeasonAir> createState() => _SeasonAirState();
}

class _SeasonAirState extends State<SeasonAir> {
  late final AppLifecycleListener _life;
  // somewhere else at every start
  late final _seconds = ValueNotifier(_start);
  final _start = Random().nextDouble() * 1000;
  final _passed = Stopwatch();
  Timer? _beat;
  var _front = true;
  var _still = false;

  @override
  void initState() {
    super.initState();
    final now = WidgetsBinding.instance.lifecycleState;
    _front = now == null || now == AppLifecycleState.resumed;
    _life = AppLifecycleListener(
      onStateChange: (state) {
        _front = state == AppLifecycleState.resumed;
        _run();
      },
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _still = MediaQuery.disableAnimationsOf(context);
    _run();
  }

  @override
  void dispose() {
    _beat?.cancel();
    _life.dispose();
    _seconds.dispose();
    super.dispose();
  }

  // a timer and not a ticker: these are small and slow, and a ticker would keep
  // the whole screen drawing at its full rate for them
  void _run() {
    final runs = _front && !_still && TickerMode.valuesOf(context).enabled;
    if (runs == (_beat != null)) return;
    if (!runs) {
      _beat?.cancel();
      _beat = null;
      _passed.stop();
      return;
    }
    _passed.start();
    _beat = Timer.periodic(
      Timings.seasonAirStep,
      (_) => _seconds.value =
          _start + _passed.elapsedMicroseconds / Duration.microsecondsPerSecond,
    );
  }

  @override
  Widget build(BuildContext context) => _still
      ? const SizedBox.shrink()
      : RepaintBoundary(
          child: CustomPaint(
            painter: _AirPainter(widget.season, _seconds),
            child: const SizedBox.expand(),
          ),
        );
}

class _AirPainter extends CustomPainter {
  const _AirPainter(this.season, this.seconds) : super(repaint: seconds);

  final SceneSeason season;
  final ValueListenable<double> seconds;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size);
    drawAir(
      canvas,
      season,
      size,
      seconds.value,
      pieces: (size.width / 56).round().clamp(9, 28),
      scale: 0.55,
      over: 8,
      slowest: 12,
      inFrame: true,
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(_AirPainter old) =>
      old.season != season || old.seconds != seconds;
}
