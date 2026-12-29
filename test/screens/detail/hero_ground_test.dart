import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/lit_cover.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/components/soft_picture.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/screens/detail/detail_shape.dart';
import 'package:konsou/screens/detail/hero_ground.dart';
import 'package:konsou/screens/detail/title_cover.dart';

import '../../support/pump_widget.dart';

PictureLook _look(String name, int width, int height) =>
    PictureLook(file: File(name), width: width, height: height, rows: const []);

void main() {
  final upright = _look('upright', 425, 600);
  final medium = _look('medium', 225, 318);
  final still = _look('still', 600, 338);
  final trailer = _look('trailer', 1280, 720);

  // the title's cover in both its sizes
  List<Override> covered(PictureLook? small, PictureLook? large) => [
    hiddenTitlesProvider.overrideWithBuild((ref, notifier) => {}),
    keptCoversProvider.overrideWithBuild(
      (ref, notifier) async => {
        if (small != null) (1, CoverSize.medium): small.file,
      },
    ),
    largeCoverProvider(1).overrideWith((ref) async => large?.file),
  ];

  // a picture that is there, with no light read from it
  List<Override> unlit(PictureLook look) => [
    pictureLookProvider(look.file.path).overrideWith((ref) async => look),
    artLightProvider(
      look.file.path,
      Palette.dark,
    ).overrideWith((ref) async => null),
  ];

  /// The picture and the light behind the names, with [gone] no longer there.
  Future<({PictureLook? picture, PictureLook? light})> behind(
    WidgetTester tester, {
    PictureLook? cover,
    List<String>? urls = const ['a', 'b'],
    Set<String> gone = const {},
  }) async {
    await pumpWidget(
      tester,
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          ...covered(medium, cover),
          for (final look in [upright, medium, still, trailer]) ...unlit(look),
          for (final url in ['a', 'b'])
            titlePictureProvider(1, url).overrideWith(
              (ref) async => gone.contains(url) ? null : trailer.file,
            ),
        ],
        child: overlayAtTopLeft(
          SizedBox(
            width: 1200,
            height: 500,
            child: Stack(
              children: [
                Positioned.fill(
                  child: HeroGround(
                    malId: 1,
                    bannerUrls: urls,
                    topHeight: 500,
                    held: const AlwaysStoppedAnimation(0),
                  ),
                ),
                const TitleCover(malId: 1, width: 226, maxHeight: 400),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final drawn = tester.widget<LitPicture>(find.byType(LitPicture));
    return (picture: drawn.look, light: drawn.lightFrom);
  }

  Size coverSize(WidgetTester tester) =>
      tester.getSize(find.byType(TitleCover));

  testWidgets("a trailer's picture stands behind the whole cover", (
    tester,
  ) async {
    final drawn = await behind(tester, cover: upright);
    expect(drawn.picture, trailer);
    expect(drawn.light, trailer);
    expect(coverSize(tester).aspectRatio, closeTo(425 / 600, 0.001));
    // another trailer does where the first has no large picture
    final second = await behind(tester, cover: upright, gone: {'a'});
    expect(second.picture, trailer);
  });

  testWidgets("with no trailer there is only the cover's light", (
    tester,
  ) async {
    final drawn = await behind(tester, cover: upright, gone: {'a', 'b'});
    expect(drawn.picture, isNull);
    expect(drawn.light, upright);
  });

  testWidgets('a wide cover stands behind and not in front', (tester) async {
    final drawn = await behind(tester, cover: still, urls: const []);
    expect(drawn.picture, still);
    expect(coverSize(tester), Size.zero);
  });

  testWidgets('nothing is drawn behind until the trailers are known', (
    tester,
  ) async {
    final drawn = await behind(tester, cover: upright, urls: null);
    expect(drawn.picture, isNull);
    expect(drawn.light, isNull);
  });

  testWidgets('the small cover does until the large one is in', (tester) async {
    await behind(tester, urls: const []);
    expect(coverSize(tester).aspectRatio, closeTo(225 / 318, 0.001));
  });

  test('a wide cover is whole and on a PC never larger than its file', () {
    Size sizeOf(double page) {
      final phone = page < 600;
      return HeroGround.wideCoverSizeFor(
        still,
        banner: HeroGround.bannerSizeFor(
          page,
          height: 500,
          shape: phone ? DetailShape.phone : DetailShape.wide,
        ),
        phone: phone,
      );
    }

    expect(sizeOf(1600), const Size(600, 338));
    for (final page in [800.0, 390.0]) {
      expect(sizeOf(page).aspectRatio, closeTo(600 / 338, 0.001));
    }
    expect(sizeOf(390).width, 390);
  });

  test('on its side a phone leaves more of the width to the names', () {
    double wordsBeside(DetailShape shape) =>
        780 -
        HeroGround.bannerSizeFor(780, height: 500, shape: shape).width -
        TitleCover.widthFor(780, shape);
    expect(
      wordsBeside(DetailShape.low),
      greaterThan(wordsBeside(DetailShape.wide) + 100),
    );
  });

  test("YouTube's larger pictures are asked for by name", () {
    final video = TitleVideo(
      title: 'PV',
      url: Uri.parse('https://www.youtube.com/watch?v=x'),
      pictureUrl: 'https://i.ytimg.com/vi/x/mqdefault.jpg',
    );
    expect(video.largePictureUrl, 'https://i.ytimg.com/vi/x/maxresdefault.jpg');
    expect(video.smallPictureUrls, [
      'https://i.ytimg.com/vi/x/sddefault.jpg',
      'https://i.ytimg.com/vi/x/mqdefault.jpg',
    ]);
    final other = TitleVideo(
      title: 'PV',
      url: video.url,
      pictureUrl: 'https://example.com/a.jpg',
    );
    expect(other.largePictureUrl, isNull);
    expect(other.smallPictureUrls, ['https://example.com/a.jpg']);
  });

  group('as the page scrolls over it the picture', () {
    const page = Size(400, 800);

    /// How strong the held picture is at each of [at], from 0 to 1, once the
    /// top has scrolled by. It is white, so its strength is what is read.
    Future<List<double>> readHeld(
      WidgetTester tester, {
      required DetailShape shape,
      required List<Offset> at,
      double held = 1,
    }) async {
      final recorder = ui.PictureRecorder();
      Canvas(recorder).drawPaint(Paint()..color = const Color(0xFFFFFFFF));
      final white = recorder.endRecording().toImageSync(320, 180);
      addTearDown(white.dispose);
      final shot = GlobalKey();
      await pumpWidget(
        tester,
        ProviderScope(
          key: UniqueKey(),
          overrides: [
            ...covered(null, null),
            ...unlit(trailer),
            softPictureProvider(
              trailer.file.path,
              Softness.slight,
            ).overrideWith((ref) async => white),
            titlePictureProvider(
              1,
              'a',
            ).overrideWith((ref) async => trailer.file),
          ],
          child: overlayAtTopLeft(
            RepaintBoundary(
              key: shot,
              child: SizedBox.fromSize(
                size: page,
                child: ColoredBox(
                  color: const Color(0xFF000000),
                  child: HeroGround(
                    malId: 1,
                    bannerUrls: const ['a'],
                    topHeight: 135,
                    held: AlwaysStoppedAnimation(held),
                    shape: shape,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final boundary =
          shot.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final bytes = (await tester.runAsync(() async {
        final image = await boundary.toImage();
        final data = await image.toByteData();
        image.dispose();
        return data;
      }))!;
      return [
        for (final Offset(:dx, :dy) in at)
          bytes.getUint8((dy.toInt() * page.width.toInt() + dx.toInt()) * 4) /
              255,
      ];
    }

    testWidgets('keeps its own size at the right on a PC, and is faint', (
      tester,
    ) async {
      // 240 by 135: 16 to 9 on the top
      final [right, left, under] = await readHeld(
        tester,
        shape: DetailShape.wide,
        at: const [Offset(395, 5), Offset(150, 5), Offset(395, 140)],
      );
      expect(right, closeTo(Tokens.heldPictureAlpha, 0.03));
      expect(left, 0);
      expect(under, 0);
    });

    testWidgets('is over the page to the middle on a phone, fading at the left '
        'and the foot', (tester) async {
      final [right, left, middle, low, under] = await readHeld(
        tester,
        shape: DetailShape.phone,
        at: const [
          Offset(395, 5),
          Offset(5, 5),
          Offset(395, 200),
          Offset(395, 450),
          Offset(395, 470),
        ],
      );
      expect(right, closeTo(Tokens.heldPictureAlpha, 0.03));
      expect(left, lessThan(0.05));
      expect(middle, inExclusiveRange(0.02, right));
      expect(low, lessThan(middle));
      // 58% of 800 is 464
      expect(under, 0);
    });

    testWidgets('is not over the sharp one at the top', (tester) async {
      final read = await readHeld(
        tester,
        shape: DetailShape.phone,
        held: 0,
        at: const [Offset(395, 5)],
      );
      expect(read.single, 0);
    });
  });
}
