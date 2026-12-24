import 'dart:math';
import 'dart:ui' as ui show Gradient, Image;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/providers.dart';
import '../../components/art_light.dart';
import '../../components/cover_hero.dart';
import '../../components/down_fade.dart';
import '../../components/fading_portal.dart';
import '../../components/motion.dart';
import '../../components/picture_fade.dart';
import '../../components/pressable.dart';
import '../../design/tokens.dart';
import 'cover_viewer.dart';
import 'expand_mark.dart';

/// The picture of the Detail top. The page stays the ground's black; the
/// title's cover stands at the right edge about as large as MAL has it, and
/// lights only what is beside it in its own colours ([ArtLight]). It has no
/// edge: it fades into its light at the left and into the page at the foot. A
/// click opens the whole cover. On a phone width it runs across the top with
/// no light. It moves with the page and never changes size.
class HeroGround extends ConsumerWidget {
  const HeroGround({
    super.key,
    required this.malId,
    this.entryId,
    this.phone = false,
  });

  final int malId;

  /// The Library entry the page was opened from: its cover flies here.
  final String? entryId;
  final bool phone;

  /// How tall the plain ground is at the foot, under the fade: the picture can
  /// shift a pixel against the jump bar while scrolling, and the seam is still
  /// ground against ground.
  static const solidFoot = Tokens.space3;

  /// How wide the picture is on a page [width] wide.
  static double artWidthFor(double width) =>
      min(Tokens.heroArtWidth, width * _artMostShare);

  // on a narrow window the picture leaves the names their room
  static const _artMostShare = 0.4;

  /// How tall the picture is on a phone page [width] wide.
  static double phoneHeightFor(double width) => width * _phoneShare;
  static const _phoneShare = 0.9;

  // how much of the picture its left edge fades over
  static const _edgeFade = 0.72;

  // how much of the height the foot fades over
  static const _footFade = 0.48;

  // how much of the room beside the picture its light crosses
  static const _lightReach = 0.6;

  static Shader _fadeLeft(Rect bounds) {
    // a mask: only the alpha counts, the colour is any opaque one
    final colors = DownFade.easeIn(Tokens.ground);
    return ui.Gradient.linear(
      bounds.topLeft,
      Offset(bounds.left + bounds.width * _edgeFade, bounds.top),
      colors,
      [for (var i = 0; i < colors.length; i++) i / (colors.length - 1)],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cover = ref.watch(largeCoverProvider(malId)).value;
    final look = cover == null
        ? null
        : ref.watch(pictureLookProvider(cover.path)).value;
    final light = cover == null || phone
        ? null
        : ref.watch(artLightProvider(cover.path)).value;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final artWidth = phone ? width : artWidthFor(width);
        final height = phone ? phoneHeightFor(width) : box.maxHeight;
        final picture = PictureFade(look: look);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: height,
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (!phone)
                      AnimatedOpacity(
                        opacity: light == null ? 0 : 1,
                        duration: chooseMotionDuration(
                          context,
                          Tokens.motionFirstFade,
                        ),
                        child: CustomPaint(
                          painter: light == null
                              ? null
                              : _LightPainter(
                                  light,
                                  artWidth: artWidth,
                                  reach: (width - artWidth) * _lightReach,
                                ),
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: artWidth,
                        height: height,
                        child: phone
                            ? picture
                            : ShaderMask(
                                blendMode: BlendMode.dstIn,
                                shaderCallback: _fadeLeft,
                                child: picture,
                              ),
                      ),
                    ),
                    Align(
                      alignment: Alignment.bottomCenter,
                      child: SizedBox(
                        height: height * _footFade,
                        width: width,
                        child: Column(
                          children: [
                            Expanded(
                              child: SizedBox(
                                width: width,
                                child: DownFade(
                                  colors: DownFade.easeIn(Tokens.ground),
                                ),
                              ),
                            ),
                            SizedBox(
                              width: width,
                              height: solidFoot,
                              child: const ColoredBox(color: Tokens.ground),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              right: 0,
              top: 0,
              width: artWidth,
              height: height,
              child: _Art(malId: malId, entryId: entryId, drawn: look != null),
            ),
          ],
        );
      },
    );
  }
}

// the picture's place: where the cover flies to, and what opens it full size
// once it is drawn
class _Art extends StatefulWidget {
  const _Art({required this.malId, required this.entryId, required this.drawn});

  final int malId;
  final String? entryId;
  final bool drawn;

  @override
  State<_Art> createState() => _ArtState();
}

class _ArtState extends State<_Art> with FadingPortalOwner<_Art> {
  @override
  Widget build(BuildContext context) {
    final place = CoverHero.melting(entryId: widget.entryId);
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      ownLayer: true,
      overlay: (context) =>
          CoverViewer(malId: widget.malId, onClose: closePortal),
      child: !widget.drawn
          ? place
          : Pressable(
              label: 'Open the cover full size',
              onPressed: openPortal,
              builder: (context, state) =>
                  ExpandMark(lit: state.hovered || state.focused, child: place),
            ),
    );
  }
}

class _LightPainter extends CustomPainter {
  const _LightPainter(
    this.light, {
    required this.artWidth,
    required this.reach,
  });

  final ui.Image light;
  final double artWidth;
  final double reach;

  // beside the picture it stretches with the window; under it, it keeps to it
  @override
  void paint(Canvas canvas, Size size) {
    final wide = light.width.toDouble(), tall = light.height.toDouble();
    final split = (wide * (1 - ArtLight.artShare)).roundToDouble();
    final edge = size.width - artWidth;
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..isAntiAlias = false;
    canvas
      ..drawImageRect(
        light,
        Rect.fromLTRB(0, 0, split, tall),
        Rect.fromLTRB(edge - reach, 0, edge, size.height),
        paint,
      )
      ..drawImageRect(
        light,
        Rect.fromLTRB(split, 0, wide, tall),
        Rect.fromLTRB(edge, 0, size.width, size.height),
        paint,
      );
  }

  @override
  bool shouldRepaint(_LightPainter old) =>
      old.light != light || old.artWidth != artWidth || old.reach != reach;
}
