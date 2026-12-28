import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/lit_cover.dart';
import '../../app/providers.dart';
import '../../components/cover_hero.dart';
import '../../components/picture_crop.dart';
import 'cover_opener.dart';
import 'title_picture.dart';

/// What is behind the names and the cover at the top of the Detail page: the
/// picture of a trailer at the right edge, or across the top on a phone, lit
/// in its own colours and falling into the ground. With no trailer picture a
/// cover that is a wide picture stands there, whole and never larger than its
/// file; with neither it is the cover's light alone, since a cover drawn that
/// large is a blur. It moves with the page and never changes size.
class HeroGround extends ConsumerWidget {
  const HeroGround({
    super.key,
    required this.malId,
    required this.bannerUrls,
    this.entryId,
    this.phone = false,
    this.low = false,
  });

  final int malId;

  /// The pictures it can show, the best first; null until they are known. Not
  /// every one is still there.
  final List<String>? bannerUrls;

  /// The Library entry the page was opened from: a wide cover flies here.
  final String? entryId;
  final bool phone;

  /// A phone on its side.
  final bool low;

  static const _bannerShape = 16 / 9;

  // on a narrow window the picture leaves the names their room
  static const _bannerMostShare = 0.68;
  static const _lowMostShare = 0.5;

  // the names lie over nearly all of it there
  static const _lowStrength = 0.45;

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
    // Streamer mode is still being read
    if (HiddenTitles.watchFor(ref, malId) ?? true) return const SizedBox();
    final cover = LitCover.watchBestLook(ref, malId);
    final wideCover = cover != null && cover.isWide ? cover : null;
    final urls = bannerUrls;
    final banner = urls == null
        ? null
        : TitlePicture.watchFirst(ref, malId, urls);
    final file = banner?.value;
    final read = file == null
        ? null
        : ref.watch(pictureLookProvider(file.path));
    final trailer = read?.value;
    // it waits, so what is behind the names changes once at most
    final waiting =
        banner == null || banner.isLoading || (read?.isLoading ?? false);
    final picture = waiting ? null : trailer ?? wideCover;
    return LayoutBuilder(
      builder: (context, box) {
        final width = box.maxWidth;
        final height = phone ? phoneHeightFor(width) : box.maxHeight;
        final room = bannerSizeFor(
          width,
          height: height,
          phone: phone,
          low: low,
        );
        final art = picture == null || picture == trailer
            ? room
            : wideCoverSizeFor(picture, banner: room, phone: phone);
        return Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: height,
              child: LitPicture(
                look: picture,
                lightFrom: waiting ? null : picture ?? cover,
                artWidth: art.width,
                artHeight: art.height,
                underWords: !phone,
                strength: low ? _lowStrength : 1,
              ),
            ),
            if (wideCover != null)
              Positioned(
                right: 0,
                top: 0,
                width: art.width,
                height: art.height,
                child: CoverOpener(
                  malId: malId,
                  ready: picture != null,
                  child: CoverHero.melting(entryId: entryId),
                ),
              ),
          ],
        );
      },
    );
  }
}
