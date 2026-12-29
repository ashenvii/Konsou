import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/main.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsou/shell/app_rail.dart';
import 'package:konsou/shell/shell_scene.dart';

import 'support/detail_app.dart';
import 'support/library_rows.dart';
import 'support/pump_widget.dart';
import 'support/render_png.dart';

final _trailer = TitleVideo(
  title: 'PV',
  url: Uri.parse('https://www.youtube.com/watch?v=a'),
  pictureUrl: 'https://i.ytimg.com/vi/a/mqdefault.jpg',
);

/// Renders the Library and the title page with real covers, which the other
/// render tests draw as grey boxes. Does nothing in `check`. Set KONSOU_SHOTS
/// to an output folder and KONSOU_ART to a folder of covers, 0.png and up.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final art = Platform.environment['KONSOU_ART'];
  final off = folder == null || art == null;

  final covers = off
      ? const <File>[]
      : [
          for (var i = 0; File('$art/$i.png').existsSync(); i++)
            File('$art/$i.png'),
        ];

  // the trailer's picture of each cover, b0.png and up, where it has one
  final banners = [
    for (var i = 0; i < covers.length; i++)
      if (File('$art/b$i.png') case final file when file.existsSync())
        file
      else
        null,
  ];

  const names = [
    'Sousou no Frieren',
    'Bakemonogatari',
    'Tougen Anki',
    'Mononoke',
    'Seishun Buta Yarou wa Bunny Girl Senpai no Yume wo Minai',
    'Black Torch',
  ];

  List<LibraryRow> rows() => [
    for (var i = 0; i < 36; i++)
      buildRow(
        'art$i',
        name: names[i % names.length],
        status: EntryStatus.values[(i * 5 + 1) % EntryStatus.values.length],
        episodesWatched: 3 + i % 9,
        addedAt: 100 - i,
        malId: 100 + i,
        hasDetails: true,
        score: i % 3 == 0 ? null : 6 + i % 5,
        malScore: 7.1 + (i % 20) / 10,
        episodes: [28, 15, 24, 12, 13, 12][i % 6],
        mediaType: ['tv', 'tv', 'tv', 'tv', 'tv', 'movie'][i % 6],
        startDate: '${2007 + i % 18}-04-01',
        seasonNumber: i % 6 == 1 ? 2 : null,
        seasonsTotal: i % 6 == 1 ? 4 : null,
        airingStatus: 'finished_airing',
      ),
  ];

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 16; i++) {
      // pictures decode off the test's clock
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 30)),
      );
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  final kept = {
    for (var i = 0; i < 36 && covers.isNotEmpty; i++)
      for (final size in CoverSize.values)
        (100 + i, size): covers[i % covers.length],
  };

  Future<void> shoot(
    WidgetTester tester, {
    required String name,
    required Size size,
    required String path,
    int cover = 0,
    String layout = 'grid',
    Offset? pointAt,
    int? press,
    ToastMessage? toast,
    Set<int> hidden = const {},
    double scroll = 0,
  }) async {
    SharedPreferences.setMockInitialValues({'library.layout': layout});
    await loadAppFonts();
    mockWindowBounds(size);
    setWindow(tester, size);
    final key = GlobalKey();
    final looks = <String, PictureLook?>{};
    await tester.runAsync(() async {
      for (final file in [...covers, ...banners.nonNulls]) {
        looks[file.path] = await PictureLook.read(file);
      }
    });
    await pushInApp(
      tester,
      path,
      scene: const ShellScene(),
      (router) => RepaintBoundary(
        key: key,
        child: ProviderScope(
          overrides: [
            keptCoversProvider.overrideWithBuild(
              (ref, notifier) async => {
                ...kept,
                for (final size in CoverSize.values)
                  for (final id in [frierenId, 1, 2, 3, 4])
                    (id, size):
                        covers[(cover + (id == frierenId ? 0 : id)) %
                            covers.length],
              },
            ),
            for (final (i, url) in sampleDetails.pictures.indexed)
              titlePictureProvider(frierenId, url).overrideWith(
                (ref) async => covers[(cover + i) % covers.length],
              ),
            for (final file in [...covers, ...banners.nonNulls])
              pictureLookProvider(file.path)
                  .overrideWith((ref) async => looks[file.path]),
            titlePictureProvider(
              frierenId,
              _trailer.largePictureUrl!,
            ).overrideWith((ref) async => banners[cover]),
            coverStoreProvider.overrideWithValue(null),
            hiddenTitlesProvider.overrideWithBuild((ref, notifier) => hidden),
            pageLinkingProvider.overrideWithValue(null),
            libraryRowsProvider.overrideWith((ref) async => rows()),
            detailPageProvider(frierenId).overrideWithBuild(
              (ref, notifier) => DetailPageData(
                details: frierenDetails(videos: [_trailer]),
                entry: frierenEntry,
              ),
            ),
            watchOrderProvider(frierenId)
                .overrideWith((ref) async => sampleWatchOrder),
            recommendedTitlesProvider(frierenId)
                .overrideWith((ref) async => sampleRecommended),
          ],
          child: KonsouApp(router: router),
        ),
      ),
    );
    await settle(tester);
    if (scroll > 0) {
      final view = find.descendant(
        of: find.byType(CustomScrollView).last,
        matching: find.byType(Scrollable),
      );
      tester.state<ScrollableState>(view.first).position.jumpTo(scroll);
      await settle(tester);
    }
    if (pointAt != null) {
      final mouse = await hoverMouse(tester);
      await mouse.moveTo(pointAt);
      await settle(tester);
    }
    if (press != null) {
      await tester.tapAt(pointAt!, buttons: press);
      await settle(tester);
    }
    if (toast != null) {
      ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)))
          .read(toastHostProvider.notifier)
          .show(toast);
      for (var i = 0; i < 8; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump(const Duration(milliseconds: 200));
      }
    }
    await capturePng(tester, key, '$folder/$name.png');
    await tester.pumpWidget(const SizedBox.shrink());
  }

  testWidgets('render the whole window with a message', (tester) async {
    await shoot(
      tester,
      name: 'art_shell',
      size: const Size(1280, 800),
      path: libraryPath,
      pointAt: const Offset(24, 772),
      toast: ToastMessage(
        'Completed',
        undo: () async {},
        rateEntryId: 'e1',
        subject: (name: 'Monogatari Series: Off & Monster Season', malId: 101),
        review: const ReviewOffer(
          entryId: 'e1',
          titles: [
            EarlierTitle(malId: 102, name: 'Bakemonogatari', isExtra: false),
            EarlierTitle(malId: 103, name: 'Nisemonogatari', isExtra: false),
          ],
        ),
      ),
    );
  }, skip: off);

  // every third title is an adult one
  final adult = {for (var i = 0; i < 36; i += 3) 100 + i, frierenId, 2};
  for (final (size, tag) in const [
    (Size(1600, 860), '1600'),
    (Size(438, 860), 'phone'),
  ]) {
    for (final layout in ['grid', 'wide', 'list']) {
      testWidgets('render the $layout in Streamer mode, $tag', (tester) async {
        await shoot(
          tester,
          name: 'streamer_${layout}_$tag',
          size: size,
          path: libraryPath,
          layout: layout,
          hidden: adult,
        );
      }, skip: off);
    }
    testWidgets('render the quick panel in Streamer mode, $tag', (
      tester,
    ) async {
      await shoot(
        tester,
        name: 'streamer_panel_$tag',
        size: size,
        path: libraryPath,
        pointAt: const Offset(100, 200),
        press: kSecondaryButton,
        hidden: adult,
      );
    }, skip: off);
    testWidgets('render the title page in Streamer mode, $tag', (tester) async {
      await shoot(
        tester,
        name: 'streamer_title_$tag',
        size: Size(size.width, 2600),
        path: buildTitlePath(frierenId),
        hidden: adult,
      );
    }, skip: off);
  }

  // what a row looks like under the pointer, and the panel a right click opens
  for (final (part, at) in const [
    ('row', Offset(400, 184)),
    ('more', Offset(1554, 264)),
    ('check', Offset(88, 344)),
  ]) {
    testWidgets('render a list row under the pointer, $part', (tester) async {
      await shoot(
        tester,
        name: 'hover_list_$part',
        size: const Size(1600, 860),
        path: libraryPath,
        layout: 'list',
        pointAt: at,
      );
    }, skip: off);
  }

  for (final (name, layout, at, size) in const [
    ('0', 'grid', Offset(180, 200), Size(1600, 860)),
    ('1', 'grid', Offset(400, 200), Size(1600, 860)),
    ('4', 'grid', Offset(1000, 200), Size(1600, 860)),
    ('list', 'list', Offset(400, 264), Size(1600, 860)),
    ('more', 'list', Offset(1554, 264), Size(1600, 860)),
    ('phone', 'grid', Offset(100, 200), Size(438, 860)),
  ]) {
    testWidgets('render the quick panel over covers, $name', (tester) async {
      await shoot(
        tester,
        name: 'art_panel_$name',
        size: size,
        path: libraryPath,
        layout: layout,
        pointAt: at,
        press: name == 'more' ? kPrimaryButton : kSecondaryButton,
      );
    }, skip: off);
  }

  for (final (size, tag) in const [
    (Size(1600, 860), '1600'),
    (Size(438, 860), 'phone'),
  ]) {
    for (final layout in ['grid', 'wide', 'list']) {
      testWidgets('render the $layout with covers, $tag', (tester) async {
        await shoot(
          tester,
          name: 'art_${layout}_$tag',
          size: size,
          path: libraryPath,
          layout: layout,
        );
      }, skip: off);
    }
    testWidgets('render the first cover full size, $tag', (tester) async {
      await shoot(
        tester,
        name: 'art_whole_$tag',
        size: size,
        path: buildTitlePath(frierenId),
        pointAt: Offset(size.width - 80, 200),
        press: kPrimaryButton,
      );
    }, skip: off);
    for (var c = 0; c < covers.length; c++) {
      testWidgets('render the title page lit by cover $c, $tag', (
        tester,
      ) async {
        await shoot(
          tester,
          name: 'art_title${c}_$tag',
          size: size,
          path: buildTitlePath(frierenId),
          cover: c,
        );
      }, skip: off);
      for (final scroll in const [180.0, 700.0]) {
        testWidgets('render the title page over picture $c, scrolled $scroll, '
            '$tag', (tester) async {
          await shoot(
            tester,
            name: 'art_held${c}_${scroll.round()}_$tag',
            size: size,
            path: buildTitlePath(frierenId),
            cover: c,
            scroll: scroll,
          );
        }, skip: off);
      }
    }
  }
}
