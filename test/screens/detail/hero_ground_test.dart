import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/lit_cover.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/design/palette.dart';
import 'package:konsou/detail/title_details.dart';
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
          hiddenTitlesProvider.overrideWithBuild((ref, notifier) => {}),
          keptCoversProvider.overrideWithBuild(
            (ref, notifier) async => {(1, CoverSize.medium): medium.file},
          ),
          largeCoverProvider(1).overrideWith((ref) async => cover?.file),
          for (final look in [upright, medium, still, trailer]) ...[
            pictureLookProvider(look.file.path)
                .overrideWith((ref) async => look),
            artLightProvider(
              look.file.path,
              Palette.dark,
            ).overrideWith((ref) async => null),
          ],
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
                Positioned.fill(child: HeroGround(malId: 1, bannerUrls: urls)),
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
        banner: HeroGround.bannerSizeFor(page, height: 500, phone: phone),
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
    double wordsBeside({required bool low}) =>
        780 -
        HeroGround.bannerSizeFor(780, height: 500, low: low).width -
        TitleCover.widthFor(780, phone: false, low: low);
    expect(wordsBeside(low: true), greaterThan(wordsBeside(low: false) + 100));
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
}
