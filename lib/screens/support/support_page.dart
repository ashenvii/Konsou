import 'dart:math' show max, min;

import 'package:flutter/widgets.dart';

import '../../components/arrive_in.dart';
import '../../components/scroll_peek.dart';
import '../../components/smooth_scroll.dart';
import '../../design/tokens.dart';
import 'nekomimi_stage.dart';
import 'support_keys.dart';
import 'support_stage.dart';
import 'support_words.dart';

/// Support on a PC: the words and the keys down the left of [picture]. Where
/// the window is low or the text large they scroll over it.
class SupportPage extends StatelessWidget {
  const SupportPage({super.key, required this.picture});

  final Widget picture;

  @override
  Widget build(BuildContext context) => SupportStage(
    builder: (context, donate) => Stack(
      fit: StackFit.expand,
      children: [
        StageLeaves(child: picture),
        LayoutBuilder(
          builder: (context, room) => SmoothScroll(
            builder: (context, controller) => ScrollPeek(
              controller: controller,
              child: SingleChildScrollView(
                controller: controller,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: min(
                      MediaQuery.textScalerOf(context)
                          .scale(Tokens.supportWordsWide),
                      room.maxWidth,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(minHeight: room.maxHeight),
                      child: _words(context, donate),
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

  Widget _words(BuildContext context, VoidCallback donate) => Stack(
    alignment: Alignment.centerLeft,
    children: [
      const Positioned.fill(child: _Shade()),
      Padding(
        padding: const EdgeInsets.fromLTRB(
          _left,
          Tokens.space5,
          _right,
          Tokens.space5,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SupportWords(
              headingSize: Tokens.supportHeadingWide,
              gap: Tokens.space4,
            ),
            SizedBox(height: NekomimiOnKey.getRoom(context)),
            ArriveIn(
              arrive: true,
              order: 0,
              rise: Tokens.supportRise,
              child: SizedBox(
                width: Tokens.supportKeyWide,
                child: DonateBlock(onPressed: donate),
              ),
            ),
            const SizedBox(height: Tokens.space4),
            const ArriveIn(
              arrive: true,
              order: 0,
              rise: Tokens.supportRise,
              child: FreeWays(),
            ),
          ],
        ),
      ),
    ],
  );

  static const _left = Tokens.railWidth + Tokens.space5;
  static const _right = 90.0;
}

// the dark behind the words, thinning out to the picture on every side. It
// grows with the words, so the last line is as clear as the middle one
class _Shade extends StatelessWidget {
  const _Shade();

  @override
  Widget build(BuildContext context) {
    // large words reach over the moon, so the dark reaches further with them
    final larger = (MediaQuery.textScalerOf(context).scale(1) - 1).clamp(0, 1);
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: Alignment.topLeft,
          radius: 1,
          colors: [
            Tokens.supportGround.withValues(alpha: 0.95),
            Tokens.supportGround.withValues(alpha: 0),
          ],
          stops: [0.55 + 0.35 * larger, 1],
          transform: const _OverWords(),
        ),
      ),
    );
  }
}

// the circle round the corner, as wide as the box is on its short side, laid
// as an ellipse over the words
class _OverWords extends GradientTransform {
  const _OverWords();

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) {
    final circle = bounds.shortestSide;
    return Matrix4.translationValues(
        bounds.left + bounds.width * 0.44,
        bounds.center.dy,
        0,
      )
      ..scaleByDouble(
        bounds.width * 0.56 / circle,
        max(400.0, bounds.height * 0.71) / circle,
        1,
        1,
      )
      ..translateByDouble(-bounds.left, -bounds.top, 0, 1);
  }
}
