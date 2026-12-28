import 'dart:ui' as ui show Gradient, Image;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../components/art_light.dart';
import '../components/down_fade.dart';
import '../components/motion.dart';
import '../components/picture_crop.dart';
import '../components/picture_fade.dart';
import '../covers/cover_size.dart';
import '../design/tokens.dart';
import 'providers.dart';

/// A title's cover drawn as a [LitPicture], on the top of the quick panel.
/// Nothing for a title Streamer mode hides.
class LitCover extends ConsumerWidget {
  const LitCover({
    super.key,
    required this.malId,
    required this.artWidth,
    this.lit = true,
    this.footFade = LitPicture.usualFootFade,
    this.foot,
  });

  final int malId;

  /// See [LitPicture].
  final double artWidth;
  final bool lit;
  final double footFade;
  final Color? foot;

  /// The title's large cover; null until there is one.
  static PictureLook? watchLook(WidgetRef ref, int malId) {
    if (_isHidden(ref, malId)) return null;
    final cover = ref.watch(largeCoverProvider(malId)).value;
    return cover == null
        ? null
        : ref.watch(pictureLookProvider(cover.path)).value;
  }

  /// The title's large cover, or the kept medium one until that is in.
  static PictureLook? watchBestLook(WidgetRef ref, int malId) {
    final large = watchLook(ref, malId);
    if (large != null || _isHidden(ref, malId)) return large;
    final medium = ref.watch(
      keptCoversProvider.select(
        (covers) => covers.value?[(malId, CoverSize.medium)],
      ),
    );
    return medium == null
        ? null
        : ref.watch(pictureLookProvider(medium.path)).value;
  }

  static bool _isHidden(WidgetRef ref, int malId) =>
      HiddenTitles.watchFor(ref, malId) ?? true;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // gone at once, not faded out
    if (_isHidden(ref, malId)) return const SizedBox.expand();
    final look = watchLook(ref, malId);
    return LitPicture(
      look: look,
      lightFrom: lit ? look : null,
      artWidth: artWidth,
      footFade: footFade,
      foot: foot,
    );
  }
}

/// A picture at the right edge of its box, lighting what is beside it in its
/// own colours ([ArtLight]). It has no edge: it fades into its light at the
/// left and into the ground, or [foot], at its foot.
class LitPicture extends ConsumerWidget {
  const LitPicture({
    super.key,
    required this.look,
    required this.lightFrom,
    required this.artWidth,
    this.artHeight,
    this.footFade = usualFootFade,
    this.underWords = false,
    this.strength = 1,
    this._foot,
  });

  /// The picture; with none there is only its light.
  final PictureLook? look;

  /// The picture the light is of; null for no light, where the picture fills
  /// its box.
  final PictureLook? lightFrom;

  /// How wide the picture is; the rest of the box is its light.
  final double artWidth;

  /// How tall the picture is, from the top; as tall as the box when null. A
  /// lower one fades into its light at its foot too.
  final double? artHeight;

  /// How much of the height the foot fades over.
  final double footFade;
  static const usualFootFade = 0.48;

  /// Whether words lie over its lower left: it is fainter there, so they read
  /// on a bright picture too.
  final bool underWords;

  /// How strong the picture is at most with [underWords], less than 1 where
  /// they lie over nearly all of it.
  final double strength;

  /// What the foot fades into: the ground, unless it stands on another fill.
  Color get foot => _foot ?? Tokens.ground;
  final Color? _foot;

  /// How tall the plain ground is at the foot, under the fade: the picture can
  /// shift a pixel against what is under it while scrolling, and the seam is
  /// still ground against ground.
  static const _solidFoot = Tokens.space3;

  // how much of the picture its left edge fades over
  static const _edgeFade = 0.72;
  static const _edgeFadeUnderWords = 0.85;

  // how much of the room beside the picture its light crosses
  static const _lightReach = 0.6;

  // how much of a lower picture its foot fades over
  static const _lowFade = 0.18;

  static Widget _fade(ShaderCallback? shader, Widget child) => shader == null
      ? child
      : ShaderMask(
          blendMode: BlendMode.dstIn,
          shaderCallback: shader,
          child: child,
        );

  // a mask: only the alpha counts, the colour is any opaque one
  static Shader _fadeFrom(Offset clear, Offset full, [double strength = 1]) {
    final colors = [
      for (final color in DownFade.easeIn(Tokens.ground))
        color.withValues(alpha: color.a * strength),
    ];
    return ui.Gradient.linear(clear, full, colors, [
      for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
    ]);
  }

  static Shader _fadeLow(Rect box) => _fadeFrom(
    box.bottomLeft,
    box.bottomLeft - Offset(0, box.height * _lowFade),
  );

  Shader _fadeLeft(Rect box) => _fadeFrom(
    box.topLeft,
    box.topLeft +
        Offset(box.width * (underWords ? _edgeFadeUnderWords : _edgeFade), 0),
  );

  Shader _fadeCorner(Rect box) => _fadeFrom(
    box.bottomLeft,
    box.bottomLeft + Offset(box.width * 0.9, -box.height * 0.6),
    strength,
  );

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
    final lightFrom = this.lightFrom;
    final light = lightFrom == null
        ? null
        : ref
              .watch(artLightProvider(lightFrom.file.path, Tokens.palette))
              .value;
    return RepaintBoundary(
      child: LayoutBuilder(
        builder: (context, box) {
          final tall = artHeight ?? box.maxHeight;
          // nothing is beside it when it is as wide as the box
          final beside = lightFrom != null && artWidth < box.maxWidth;
          return Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.none,
            children: [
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
                alignment: Alignment.topRight,
                child: SizedBox(
                  width: artWidth,
                  height: tall,
                  child: _fade(
                    tall < box.maxHeight ? _fadeLow : null,
                    _fade(
                      underWords ? _fadeCorner : null,
                      _fade(beside ? _fadeLeft : null, PictureFade(look: look)),
                    ),
                  ),
                ),
              ),
              // a pixel past the foot, so a box drawn between two pixels does
              // not let the picture through at its edge
              Positioned(
                left: 0,
                right: 0,
                bottom: -1,
                height: box.maxHeight * footFade,
                child: _fadeFoot(box.maxHeight * footFade),
              ),
            ],
          );
        },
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
