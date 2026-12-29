import 'dart:math';
import 'dart:ui' as ui show Gradient, Image;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/lit_cover.dart';
import '../../app/providers.dart';
import '../../components/cover_hero.dart';
import '../../components/down_fade.dart';
import '../../components/motion.dart';
import '../../components/picture_crop.dart';
import '../../components/soft_picture.dart';
import '../../design/tokens.dart';
import 'cover_opener.dart';
import 'title_picture.dart';

/// What is behind the Detail page. At its top that is the picture of a trailer
/// at the right edge, or across the top on a phone, lit in its own colours and
/// falling into the ground. With no trailer picture a cover that is a wide
/// picture stands there, whole and never larger than its file; with neither it
/// is the cover's light alone, since a cover drawn that large is a blur.
///
/// It does not move with the page. As that scrolls over it ([held]) its light
/// goes and it is left faint and a little soft, fading into the ground at its
/// left and its foot, so words read on it: at its own size on a PC, across the
/// page and taller on a phone. An upright cover comes in there too, soft enough
/// that its size does not show.
class HeroGround extends ConsumerWidget {
  const HeroGround({
    super.key,
    required this.malId,
    required this.bannerUrls,
    required this.topHeight,
    required this.held,
    this.phone = false,
    this.low = false,
  });

  final int malId;

  /// The pictures it can show, the best first; null until they are known. Not
  /// every one is still there.
  final List<String>? bannerUrls;

  /// How tall the page's top is, which the picture fills on a wide page.
  final double topHeight;

  /// From 0 at the page's top to 1 once it has scrolled far enough.
  final ValueListenable<double> held;
  final bool phone;

  /// A phone on its side.
  final bool low;

  static const _bannerShape = 16 / 9;

  // on a narrow window the picture leaves the names their room
  static const _bannerMostShare = 0.68;
  static const _lowMostShare = 0.5;

  // the names lie over nearly all of it there
  static const _lowStrength = 0.45;

  // how much of a phone's page the held picture takes, from the top
  static const _phoneHeldShare = 0.58;

  /// How large the picture is on a page [width] wide with a top [height] tall.
  static Size bannerSizeFor(
    double width, {
    required double height,
    bool phone = false,
    bool low = false,
  }) => phone
      ? Size(width, width / _bannerShape)
      : Size(
          min(
            height * _bannerShape,
            width * (low ? _lowMostShare : _bannerMostShare),
          ),
          height,
        );

  /// How tall the pictures are on a phone page [width] wide: the cover hangs
  /// out of the picture at its foot.
  static double phoneHeightFor(double width) =>
      width / _bannerShape + _phoneHang;
  static const _phoneHang = 80.0;

  /// How large a cover that is a wide picture is drawn where a trailer's would
  /// be [banner] large.
  static Size wideCoverSizeFor(
    PictureLook cover, {
    required Size banner,
    required bool phone,
  }) {
    // a phone has more pixels to a step, but nothing is beside it there
    final wide = phone ? banner.width : min(banner.width, cover.width * 1.0);
    final drawn = min(
      wide,
      (phone ? phoneHeightFor(banner.width) : banner.height) * cover.shape,
    );
    return Size(drawn, drawn / cover.shape);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final behind = _Behind.watch(ref, malId, bannerUrls);
    if (behind == null) return const SizedBox();
    final _Behind(:picture, :cover) = behind;
    final shown = picture ?? cover;
    final soft = behind.waiting || shown == null
        ? null
        : ref
              .watch(
                softPictureProvider(
                  shown.file.path,
                  picture == null ? Softness.full : Softness.slight,
                ),
              )
              .value;
    return LayoutBuilder(
      builder: (context, page) {
        final width = page.maxWidth;
        final height = phone ? phoneHeightFor(width) : topHeight;
        final art = behind.sizeIn(
          width,
          height: height,
          phone: phone,
          low: low,
        );
        final box = Offset(width - art.width, 0) & art;
        final heldBox = phone
            ? Offset.zero & Size(width, page.maxHeight * _phoneHeldShare)
            : box;
        // with less motion asked for, or nothing sharp there to grow out of,
        // it only fades
        final grows =
            picture != null && !MediaQuery.disableAnimationsOf(context);
        final from = grows ? box : heldBox;
        return ClipRect(
          child: Stack(
            children: [
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: height,
                child: ValueListenableBuilder(
                  valueListenable: held,
                  builder: (context, share, child) => FadeTransition(
                    opacity: AlwaysStoppedAnimation(1 - share),
                    child: Transform(
                      transform: _grow(shown, from, heldBox, share),
                      child: child,
                    ),
                  ),
                  child: LitPicture(
                    look: picture,
                    lightFrom: behind.waiting ? null : shown,
                    artWidth: art.width,
                    artHeight: art.height,
                    underWords: !phone,
                    strength: low ? _lowStrength : 1,
                  ),
                ),
              ),
              Positioned.fill(
                child: AnimatedOpacity(
                  opacity: soft == null ? 0 : 1,
                  duration: chooseMotionDuration(
                    context,
                    Tokens.motionFirstFade,
                  ),
                  child: RepaintBoundary(
                    child: CustomPaint(
                      painter: soft == null
                          ? null
                          : _HeldPainter(
                              soft,
                              look: shown!,
                              from: from,
                              to: heldBox,
                              share: held,
                            ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // the sharp picture grows with the soft one coming in over it, so the two
  // always lie on each other
  static Matrix4 _grow(PictureLook? look, Rect from, Rect to, double share) {
    if (look == null || share == 0 || from == to) return Matrix4.identity();
    final start = placeCropped(look, from);
    final now = Rect.lerp(start, placeCropped(look, to), share)!;
    final scale = now.width / start.width;
    return Matrix4.translationValues(
      now.left - start.left * scale,
      now.top - start.top * scale,
      0,
    )..scaleByDouble(scale, scale, 1, 1);
  }
}

/// The place of a cover that is a wide picture, over where [HeroGround] draws
/// it: a click opens it, and it flies here from the Library. Nothing for any
/// other cover.
class WideCoverSpot extends ConsumerWidget {
  const WideCoverSpot({
    super.key,
    required this.malId,
    required this.bannerUrls,
    this.entryId,
    this.phone = false,
    this.low = false,
  });

  final int malId;

  /// See [HeroGround].
  final List<String>? bannerUrls;

  /// The Library entry the page was opened from.
  final String? entryId;
  final bool phone;
  final bool low;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final behind = _Behind.watch(ref, malId, bannerUrls);
    if (behind == null || behind.wideCover == null) return const SizedBox();
    return LayoutBuilder(
      builder: (context, box) => Align(
        alignment: Alignment.topRight,
        child: SizedBox.fromSize(
          size: behind.sizeIn(
            box.maxWidth,
            height: phone
                ? HeroGround.phoneHeightFor(box.maxWidth)
                : box.maxHeight,
            phone: phone,
            low: low,
          ),
          child: CoverOpener(
            malId: malId,
            ready: behind.picture != null,
            child: CoverHero.melting(entryId: entryId),
          ),
        ),
      ),
    );
  }
}

// what a title has to stand behind its page
class _Behind {
  const _Behind({
    required this.cover,
    required this.trailer,
    required this.waiting,
  });

  final PictureLook? cover;
  final PictureLook? trailer;

  // it waits, so what is behind the names changes once at most
  final bool waiting;

  PictureLook? get wideCover => (cover?.isWide ?? false) ? cover : null;

  // what is drawn sharp at the top
  PictureLook? get picture => waiting ? null : trailer ?? wideCover;

  // null for a title Streamer mode hides, or while that is still being read
  static _Behind? watch(WidgetRef ref, int malId, List<String>? urls) {
    if (HiddenTitles.watchFor(ref, malId) ?? true) return null;
    final banner = urls == null
        ? null
        : TitlePicture.watchFirst(ref, malId, urls);
    final file = banner?.value;
    final read = file == null
        ? null
        : ref.watch(pictureLookProvider(file.path));
    return _Behind(
      cover: LitCover.watchBestLook(ref, malId),
      trailer: read?.value,
      waiting: banner == null || banner.isLoading || (read?.isLoading ?? false),
    );
  }

  Size sizeIn(
    double width, {
    required double height,
    required bool phone,
    required bool low,
  }) {
    final room = HeroGround.bannerSizeFor(
      width,
      height: height,
      phone: phone,
      low: low,
    );
    final picture = this.picture;
    return picture == null || picture == trailer
        ? room
        : HeroGround.wideCoverSizeFor(picture, banner: room, phone: phone);
  }
}

class _HeldPainter extends CustomPainter {
  _HeldPainter(
    this.picture, {
    required this.look,
    required this.from,
    required this.to,
    required this.share,
  }) : super(repaint: share);

  final ui.Image picture;
  final PictureLook look;

  // where it is as it comes in, and where it ends
  final Rect from;
  final Rect to;
  final ValueListenable<double> share;

  // how much of it fades at the left and at its foot
  static const _leftFade = 0.7;
  static const _footFade = 0.85;

  @override
  void paint(Canvas canvas, Size size) {
    final share = this.share.value;
    if (share == 0) return;
    final box = Rect.lerp(from, to, share)!;
    final place = Rect.lerp(
      placeCropped(look, from),
      placeCropped(look, to),
      share,
    )!;
    canvas
      ..saveLayer(
        box,
        Paint()
          ..color = Tokens.ground.withValues(
            alpha: Tokens.heldPictureAlpha * share,
          ),
      )
      ..clipRect(box)
      ..drawImageRect(
        picture,
        Offset.zero & Size(picture.width.toDouble(), picture.height.toDouble()),
        place,
        Paint()..filterQuality = FilterQuality.medium,
      )
      ..drawRect(
        box,
        _mask(box.topLeft, box.topLeft + Offset(box.width * _leftFade, 0)),
      )
      ..drawRect(
        box,
        _mask(
          box.bottomLeft,
          box.bottomLeft - Offset(0, box.height * _footFade),
        ),
      )
      ..restore();
  }

  // only the alpha counts, the colour is any opaque one
  static Paint _mask(Offset clear, Offset full) {
    final colors = DownFade.easeIn(Tokens.ground);
    return Paint()
      ..blendMode = BlendMode.dstIn
      ..shader = ui.Gradient.linear(clear, full, colors, [
        for (var i = 0; i < colors.length; i++) i / (colors.length - 1),
      ]);
  }

  @override
  bool shouldRepaint(_HeldPainter old) =>
      old.picture != picture ||
      old.look != look ||
      old.from != from ||
      old.to != to ||
      old.share != share;
}
