import 'dart:ui' as ui show Gradient, Image;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/art_light.dart';
import '../components/down_fade.dart';
import '../components/motion.dart';
import '../components/picture_crop.dart';
import '../components/picture_fade.dart';
import '../design/tokens.dart';
import 'providers.dart';

/// A title's cover at the right edge of its box, lighting what is beside it
/// in its own colours ([ArtLight]). It has no edge: it fades into its light at
/// the left and into the ground, or [foot], at its foot. The Detail top and the
/// quick panel's top are drawn with it. Nothing for a title Streamer mode hides.
class LitCover extends ConsumerWidget {
  const LitCover({
    super.key,
    required this.malId,
    required this.artWidth,
    this.lit = true,
    this.footFade = 0.48,
    this._foot,
  });

  final int malId;

  /// How wide the picture is; the rest of the box is its light.
  final double artWidth;

  /// Off where the picture fills its box, with nothing beside it to light.
  final bool lit;

  /// How much of the height the foot fades over.
  final double footFade;

  /// What the foot fades into: the ground, unless it stands on another fill.
  Color get foot => _foot ?? Tokens.ground;
  final Color? _foot;

  /// How tall the plain ground is at the foot, under the fade: the picture can
  /// shift a pixel against what is under it while scrolling, and the seam is
  /// still ground against ground.
  static const _solidFoot = Tokens.space3;

  /// The title's cover as it is drawn here; null until there is one.
  static PictureLook? watchLook(WidgetRef ref, int malId) {
    if (_isHidden(ref, malId)) return null;
    final cover = ref.watch(largeCoverProvider(malId)).value;
    return cover == null
        ? null
        : ref.watch(pictureLookProvider(cover.path)).value;
  }

  static bool _isHidden(WidgetRef ref, int malId) =>
      HiddenTitles.watchFor(ref, malId) ?? true;

  // how much of the picture its left edge fades over
  static const _edgeFade = 0.72;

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

  // one fill to its end, plain ground from [_solidFoot] on
  Widget _fadeFoot(double height) {
    final fade = DownFade.easeIn(foot);
    final share = 1 - _solidFoot / height;
    return DownFade(
      colors: [...fade, foot],
      stops: [
        for (var i = 0; i < fade.length; i++) share * i / (fade.length - 1),
        1,
      ],
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // gone at once, not faded out
    if (_isHidden(ref, malId)) return const SizedBox.expand();
    final look = watchLook(ref, malId);
    final light = look == null || !lit
        ? null
        : ref.watch(artLightProvider(look.file.path, Tokens.palette)).value;
    final picture = PictureFade(look: look);
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) => Stack(
          fit: StackFit.expand,
          clipBehavior: Clip.none,
          children: [
            if (lit)
              AnimatedOpacity(
                opacity: light == null ? 0 : 1,
                duration: chooseMotionDuration(context, Tokens.motionFirstFade),
                child: CustomPaint(
                  painter: light == null
                      ? null
                      : _LightPainter(
                          light,
                          artWidth: artWidth,
                          reach: (box.maxWidth - artWidth) * _lightReach,
                        ),
                ),
              ),
            Align(
              alignment: Alignment.centerRight,
              child: SizedBox(
                width: artWidth,
                height: box.maxHeight,
                child: lit
                    ? ShaderMask(
                        blendMode: BlendMode.dstIn,
                        shaderCallback: _fadeLeft,
                        child: picture,
                      )
                    : picture,
              ),
            ),
            // a pixel past the foot, so a box drawn between two pixels does not
            // let the picture through at its edge
            Positioned(
              left: 0,
              right: 0,
              bottom: -1,
              height: box.maxHeight * footFade,
              child: _fadeFoot(box.maxHeight * footFade),
            ),
          ],
        ),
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
