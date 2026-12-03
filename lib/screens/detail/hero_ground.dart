import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../components/down_fade.dart';
import '../../components/picture_fade.dart';
import '../../design/tokens.dart';

/// The ground of the Detail top, lit by the title's own cover: the large
/// cover blurred, darkened and a little more saturated, falling into the
/// chassis at the foot.
class HeroGround extends ConsumerWidget {
  const HeroGround({super.key, required this.malId});

  final int malId;

  /// How tall the plain chassis is at the foot, under the fade.
  static const solidFoot = Tokens.space3;

  /// Darkens by [Tokens.heroBrightness] and saturates by
  /// [Tokens.heroSaturate], as CSS's brightness() and saturate() do.
  static const light = ColorFilter.matrix(_light);

  static const _b = Tokens.heroBrightness;
  static const _s = Tokens.heroSaturate;
  static const _light = <double>[
    _b * (0.2126 + 0.7874 * _s),
    _b * (0.7152 - 0.7152 * _s),
    _b * (0.0722 - 0.0722 * _s),
    0,
    0, //
    _b * (0.2126 - 0.2126 * _s),
    _b * (0.7152 + 0.2848 * _s),
    _b * (0.0722 - 0.0722 * _s),
    0,
    0, //
    _b * (0.2126 - 0.2126 * _s),
    _b * (0.7152 - 0.7152 * _s),
    _b * (0.0722 + 0.9278 * _s),
    0,
    0, //
    0, 0, 0, 1, 0,
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final file = ref.watch(largeCoverProvider(malId)).value;
    final look = file == null
        ? null
        : ref.watch(pictureLookProvider(file.path)).value;
    // the foot is plain chassis for [solidFoot], so the picture can shift a
    // pixel or two against the jump bar while scrolling and the seam is
    // still chassis against chassis
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            bottom: solidFoot,
            child: ClipRect(
              child: ImageFiltered(
                imageFilter: ImageFilter.blur(
                  sigmaX: Tokens.heroBlur,
                  sigmaY: Tokens.heroBlur,
                  tileMode: TileMode.clamp,
                ),
                child: ColorFiltered(
                  colorFilter: light,
                  child: PictureFade(look: look),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: solidFoot + 1,
            child: ColoredBox(color: Tokens.chassisTop),
          ),
          Positioned.fill(
            bottom: solidFoot,
            child: DownFade(
              colors: [
                Tokens.chassisTop.withValues(alpha: 0),
                Tokens.chassisTop,
              ],
              stops: const [Tokens.heroFadeFrom, 1],
            ),
          ),
        ],
      ),
    );
  }
}
