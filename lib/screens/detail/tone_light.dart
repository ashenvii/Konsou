import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../components/spring_to.dart';
import '../../design/tokens.dart';

/// Light from a title's cover, for the few surfaces of the Detail page that
/// take its tone. [builder] gets the tone and how strongly to draw it, from 0
/// to 1: half for a tone near garnet's hue, and 0 for a grey cover or while
/// the tone is read. A saved tone is drawn at once; one worked out just now
/// fades in on the app spring (at once under reduced motion).
class ToneLight extends ConsumerWidget {
  const ToneLight({
    super.key,
    required this.malId,
    required this.builder,
    this.child,
  });

  final int malId;
  final Widget Function(
    BuildContext context,
    Color tone,
    double strength,
    Widget? child,
  )
  builder;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tone = ref.watch(coverToneProvider(malId)).value;
    return SpringTo(
      // a saved tone mounts a new spring already at full; while the tone is
      // read the spring waits at 0, so one worked out fresh rises from there
      key: ValueKey(tone?.fresh ?? true),
      value: tone == null ? 0 : 1,
      child: child,
      builder: (context, share, child) {
        if (tone == null) return child ?? const SizedBox.shrink();
        final strength = share.clamp(0.0, 1.0) * (tone.nearPop ? 0.5 : 1);
        return builder(context, tone.color, strength, child);
      },
    );
  }

  /// [alpha] of [tone] eased out to nothing over a few stops, so a faint
  /// gradient on the dark ground does not show steps.
  static List<Color> fade(Color tone, double alpha) => [
    for (final at in stops)
      tone.withValues(alpha: alpha * (1 - at * at * (3 - 2 * at))),
  ];

  /// Where [fade]'s colours sit, from 0 to 1.
  static const stops = [0.0, 0.2, 0.4, 0.6, 0.8, 1.0];
}

/// The tone glowing behind the poster: an oval from the poster's middle out
/// past its edges by [Tokens.toneGlowReach] of its width.
class ToneGlow extends StatelessWidget {
  const ToneGlow({super.key, required this.tone, required this.strength});

  final Color tone;
  final double strength;

  /// How far the glow reaches past the poster's edges.
  static const reach = Tokens.toneGlowReach * Tokens.detailPosterWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) => DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          colors: ToneLight.fade(tone, Tokens.toneGlow * strength),
          stops: ToneLight.stops,
          // a circle on the box's width, stretched to its height
          transform: _Stretch(box.maxHeight / box.maxWidth),
        ),
      ),
    ),
  );
}

class _Stretch extends GradientTransform {
  const _Stretch(this.tall);

  final double tall;

  @override
  Matrix4? transform(Rect bounds, {TextDirection? textDirection}) {
    final middle = bounds.center;
    return Matrix4.identity()
      ..translateByDouble(middle.dx, middle.dy, 0, 1)
      ..scaleByDouble(1, tall, 1, 1)
      ..translateByDouble(-middle.dx, -middle.dy, 0, 1);
  }
}
