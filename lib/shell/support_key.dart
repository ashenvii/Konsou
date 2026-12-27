import 'dart:math' show pi;

import 'package:flutter/widgets.dart';

import '../components/hover_tip.dart';
import '../components/popover_placement.dart';
import '../components/pressable.dart';
import '../components/spring_to.dart';
import '../design/tokens.dart';
import 'bar_key.dart';
import 'scene_shapes.dart';

/// Support in the title bar: a heart that hangs from the tree's branch and
/// opens into a flower of five hearts under the pointer or the focus.
class SupportKey extends StatelessWidget {
  const SupportKey({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => HoverTip(
    label: 'Support Konsou',
    place: placePopover,
    child: Pressable(
      label: 'Support',
      onPressed: onPressed,
      ring: false,
      builder: (context, state) => BarKey(
        // the flower is the hover, so the key keeps no wash of its own
        lit: false,
        sunk: state.pressed,
        focused: state.focused,
        sunkAlpha: 0,
        child: SpringTo(
          value: state.hovered || state.focused ? 1 : 0,
          response: Tokens.flowerResponse,
          damping: Tokens.springLiftDamping,
          builder: (context, open, _) =>
              CustomPaint(painter: _HeartPainter(open)),
        ),
      ),
    ),
  );
}

/// The Support heart at rest, for a key that says it in words too.
class SupportHeart extends StatelessWidget {
  const SupportHeart({super.key});

  @override
  Widget build(BuildContext context) =>
      const CustomPaint(painter: _HeartPainter(0), child: SizedBox.expand());
}

class _HeartPainter extends CustomPainter {
  const _HeartPainter(this.open);

  /// 0 is the heart, 1 the flower. The spring runs a little past both.
  final double open;

  static final _heart = buildPath(
    'M0,-8L-2,-10H-4L-6,-8V-6L0,0L6,-6V-8L4,-10H2Z',
  );

  @override
  void paint(Canvas canvas, Size size) {
    // the petals and their colour are there early, while they still spread
    final shown = (open * 2).clamp(0.0, 1.0);
    final scale = 1.25 + (0.98 - 1.25) * open;
    canvas.translate(size.width / 2, size.height / 2);
    final fill = Paint()..color = Tokens.red.withValues(alpha: shown);
    // the first is the heart itself; the others start behind it
    for (var petal = 0; petal < 5; petal++) {
      if (petal > 0 && shown == 0) break;
      final edge = Color.lerp(Tokens.red, Tokens.railFill, shown)!;
      final line = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = (1.5 - 0.5 * shown) / scale
        ..color = petal == 0 ? edge : edge.withValues(alpha: shown);
      // the short way round, so they fan out to both sides
      final turn = (petal > 2 ? petal - 5 : petal) * 2 * pi / 5;
      canvas
        ..save()
        ..translate(0, 7 * (1 - open))
        ..rotate(turn * open)
        ..scale(scale)
        ..drawPath(_heart, fill)
        ..drawPath(_heart, line)
        ..restore();
    }
    if (shown > 0) {
      canvas.drawCircle(
        Offset.zero,
        1.8,
        Paint()..color = Tokens.flowerCore.withValues(alpha: shown),
      );
    }
  }

  @override
  bool shouldRepaint(_HeartPainter old) => old.open != open;
}
