import 'dart:ui' as ui show Gradient;
import 'dart:ui' show ImageFilter, TileMode;

import 'package:flutter/foundation.dart' show ValueListenable;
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
/// fades out down its height. Pulled down past the top of the page, both
/// grow from their foot to fill the space the bounce opens, so the top never
/// shows the bare chassis above it.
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
  // how far the page is pulled down past its top; 0 the rest of the time, so
  // an ordinary scroll never rebuilds the ground
  final _stretch = ValueNotifier(0.0);
  ScrollPosition? _position;

  // the banner's fade, kept for its height
  Shader? _mask;
  double? _maskHeight;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final position = Scrollable.maybeOf(context)?.position;
    if (position == _position) return;
    _position?.removeListener(_readStretch);
    _position = position?..addListener(_readStretch);
  }

  void _readStretch() {
    final position = _position!;
    _stretch.value = position.hasPixels && position.pixels < 0
        ? -position.pixels
        : 0;
  }

  @override
  void dispose() {
    _position?.removeListener(_readStretch);
    _stretch.dispose();
    super.dispose();
  }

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
      child: LayoutBuilder(
        builder: (context, constraints) {
          final lit = constraints.maxHeight - HeroGround.solidFoot;
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                bottom: HeroGround.solidFoot,
                child: _Grow(
                  key: const Key('hero-light'),
                  stretch: _stretch,
                  height: lit,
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
                child: _Grow(
                  key: const Key('hero-banner'),
                  stretch: _stretch,
                  height: Tokens.heroBannerHeight,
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
          );
        },
      ),
    );
  }
}

/// [child] grown from its foot by [stretch], so its top reaches up into the
/// space a bounce past the page's top opens. A scale, not a new size, so
/// nothing under it is laid out again.
class _Grow extends StatelessWidget {
  const _Grow({
    super.key,
    required this.stretch,
    required this.height,
    required this.child,
  });

  final ValueListenable<double> stretch;
  final double height;
  final Widget child;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: stretch,
    builder: (context, pulled, child) => Transform.scale(
      scale: height <= 0 ? 1 : (height + pulled) / height,
      alignment: Alignment.bottomCenter,
      child: child,
    ),
    child: child,
  );
}
