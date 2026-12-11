import 'dart:ui' as ui show Gradient;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../components/down_fade.dart';
import '../../components/picture_fade.dart';
import '../../design/tokens.dart';

/// The ground of the Detail top, lit by the title's own cover: the large
/// cover blurred, darkened and a little more saturated, falling into the
/// chassis at the foot. Over it, across the top, [bannerUrl] (one of MAL's
/// pictures, or the cover again when there is none) as a soft banner that
/// fades out down its height. It moves with the page and never changes size,
/// so a bounce past the top shows the chassis above it, as any list's does.
class HeroGround extends ConsumerStatefulWidget {
  const HeroGround({super.key, required this.malId, this.bannerUrl});

  final int malId;
  final String? bannerUrl;

  /// How tall the plain chassis is at the foot, under the fade.
  static const solidFoot = Tokens.space3;

  /// Darkens by [Tokens.heroBrightness] and saturates by
  /// [Tokens.heroSaturate], as CSS's brightness() and saturate() do.
  static final light = _lightFilter(Tokens.heroBrightness, Tokens.heroSaturate);

  /// The banner's: [Tokens.heroBannerBrightness] and
  /// [Tokens.heroBannerSaturate].
  static final bannerLight = _lightFilter(
    Tokens.heroBannerBrightness,
    Tokens.heroBannerSaturate,
  );

  static ColorFilter _lightFilter(double b, double s) => ColorFilter.matrix([
    b * (0.2126 + 0.7874 * s),
    b * (0.7152 - 0.7152 * s),
    b * (0.0722 - 0.0722 * s),
    0,
    0, //
    b * (0.2126 - 0.2126 * s),
    b * (0.7152 + 0.2848 * s),
    b * (0.0722 - 0.0722 * s),
    0,
    0, //
    b * (0.2126 - 0.2126 * s),
    b * (0.7152 - 0.7152 * s),
    b * (0.0722 + 0.9278 * s),
    0,
    0, //
    0, 0, 0, 1, 0,
  ]);

  @override
  ConsumerState<HeroGround> createState() => _HeroGroundState();
}

class _HeroGroundState extends ConsumerState<HeroGround> {
  // the banner's fade, kept for its height
  Shader? _mask;
  double? _maskHeight;

  Shader _fade(Rect bounds) {
    if (_mask == null || _maskHeight != bounds.height) {
      _maskHeight = bounds.height;
      _mask = ui.Gradient.linear(
        bounds.topCenter,
        bounds.bottomCenter,
        // a mask: only the alpha counts, the colour is any opaque one
        [Tokens.chassisTop, Tokens.chassisTop.withValues(alpha: 0)],
        const [Tokens.heroBannerFadeFrom, 1],
      );
    }
    return _mask!;
  }

  @override
  Widget build(BuildContext context) {
    final cover = ref.watch(largeCoverProvider(widget.malId)).value;
    final coverLook = cover == null
        ? null
        : ref.watch(pictureLookProvider(cover.path)).value;
    final url = widget.bannerUrl;
    final picture = url == null
        ? null
        : ref.watch(titlePictureProvider(widget.malId, url)).value;
    final bannerLook = url == null
        ? coverLook
        : picture == null
        ? null
        : ref.watch(pictureLookProvider(picture.path)).value;
    // the foot is plain chassis for [solidFoot], so the picture can shift a
    // pixel or two against the jump bar while scrolling and the seam is
    // still chassis against chassis
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            bottom: HeroGround.solidFoot,
            child: KeyedSubtree(
              key: const Key('hero-light'),
              child: ClipRect(
                child: ImageFiltered(
                  imageFilter: ImageFilter.blur(
                    sigmaX: Tokens.heroBlur,
                    sigmaY: Tokens.heroBlur,
                    tileMode: TileMode.clamp,
                  ),
                  child: ColorFiltered(
                    colorFilter: HeroGround.light,
                    child: PictureFade(look: coverLook),
                  ),
                ),
              ),
            ),
          ),
          const Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            height: HeroGround.solidFoot + 1,
            child: ColoredBox(color: Tokens.chassisTop),
          ),
          Positioned.fill(
            bottom: HeroGround.solidFoot,
            child: DownFade(
              colors: [
                Tokens.chassisTop.withValues(alpha: 0),
                Tokens.chassisTop,
              ],
              stops: const [Tokens.heroFadeFrom, 1],
            ),
          ),
          Positioned(
            left: 0,
            right: 0,
            top: 0,
            height: Tokens.heroBannerHeight,
            child: KeyedSubtree(
              key: const Key('hero-banner'),
              child: ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: _fade,
                child: ClipRect(
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(
                      sigmaX: Tokens.heroBannerBlur,
                      sigmaY: Tokens.heroBannerBlur,
                      tileMode: TileMode.clamp,
                    ),
                    child: ColorFiltered(
                      colorFilter: HeroGround.bannerLight,
                      child: PictureFade(look: bannerLook),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
