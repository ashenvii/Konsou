import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/theme_song.dart';
import 'package:konsou/detail/title_details.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/gallery/detail_parts_section.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/detail_app.dart';
import 'support/render_png.dart';
import 'support/pump_widget.dart';

/// Renders the whole Detail page, unscrolled in a tall window, for titles
/// with very different data: long names, little data, a film, large text, a
/// mid-size window and a phone. Does nothing in `check`. Set KONSOU_SHOTS to
/// an output folder and run this file.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];

  TitleDetails longOne() => frierenDetails().copyWithForShots(
    name:
        'Kono Subarashii Sekai ni Shukufuku wo! 3: Bonus Stage of the Long '
        'Winter Holiday Special Collection',
    otherName:
        'KonoSuba: God\'s Blessing on This Wonderful World! 3 Bonus Stage '
        'Collection Edition',
    studios: ['Drive', 'Studio Deen', 'J.C.Staff', 'Kadokawa'],
    genres: [
      'Action',
      'Adventure',
      'Comedy',
      'Fantasy',
      'Isekai',
      'Parody',
      'Romance',
      'Slice of Life',
      'Supernatural',
      'Magic',
    ],
    openings: const [
      ThemeSong(
        number: '1',
        name: 'A Very Long Opening Song Name That Keeps Going Past the Column',
        nativeName: 'とても長いオープニングの名前',
        artist: 'An Artist With a Long Name feat. Another Long Name',
        episodes: 'eps 1-11, 13-24',
      ),
    ],
    endings: const [],
  );

  const film = TitleDetails(
    malId: frierenId,
    name: 'Kimi no Na wa.',
    otherName: 'Your Name.',
    isFull: true,
    fetchedAt: 0,
    mediaType: 'movie',
    airingStatus: 'finished_airing',
    episodes: 1,
    startDate: '2016-08-26',
    studios: ['CoMix Wave Films'],
    genres: ['Award Winning', 'Drama', 'Supernatural'],
    synopsis: 'Two strangers wake up in each other\'s bodies.',
    score: 8.83,
    rank: 24,
    popularity: 12,
    secondsPerEpisode: 6360,
    source: 'original',
    rating: 'pg_13',
  );

  const bare = TitleDetails(
    malId: frierenId,
    name: '劇場版 ハイキュー!! ゴミ捨て場の決戦',
    isFull: true,
    fetchedAt: 0,
  );

  final completedEntry = TitleEntry(
    entryId: 'a',
    status: EntryStatus.parse('completed'),
    episodesWatched: 1,
    malId: frierenId,
    notes:
        'Saw it in the cinema with the whole group, then twice more at home. '
        'The second half lands harder every time; worth the rewatch with the '
        'commentary track on the disc.',
    finishedWatches: const [],
  );

  testWidgets('render detail variants', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await loadAppFonts();
    mockWindowBounds(const Size(1280, 800));
    addTearDown(tester.view.reset);
    tester.view.devicePixelRatio = 1;

    Future<void> shot(
      String name, {
      required DetailPageData page,
      Size size = const Size(1280, 2600),
      double textScale = 1,
      WatchOrder order = const WatchOrder([]),
      bool openMore = false,
    }) async {
      tester.view.physicalSize = size;
      tester.platformDispatcher.textScaleFactorTestValue = textScale;
      final key = GlobalKey();
      await pushInApp(
        tester,
        buildTitlePath(frierenId),
        (router) => RepaintBoundary(
          key: key,
          child: detailApp(router, page: page, order: order),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      await tester.pump(const Duration(seconds: 1));
      if (openMore) {
        await tester.tap(find.text('More'));
        await tester.pump(const Duration(seconds: 1));
      }
      await capturePng(tester, key, '$folder/v_$name.png');
      await tester.pumpWidget(const SizedBox.shrink());
      tester.platformDispatcher.clearTextScaleFactorTestValue();
    }

    final onList = DetailPageData(
      details: frierenDetails(),
      entry: frierenEntry,
    );
    await shot('frieren', page: onList, order: sampleWatchOrder);
    await shot(
      'frieren_open',
      page: onList,
      order: sampleWatchOrder,
      openMore: true,
    );
    await shot(
      'phone_open',
      page: onList,
      openMore: true,
      size: const Size(390 + Tokens.railWidth, 2200),
    );
    await shot(
      'long',
      page: DetailPageData(details: longOne(), entry: frierenEntry),
    );
    await shot(
      'film_completed',
      page: DetailPageData(details: film, entry: completedEntry),
    );
    await shot('bare_not_on_list', page: const DetailPageData(details: bare));
    const few = TitleDetails(
      malId: frierenId,
      name: 'Kaze no Todoku Machi',
      isFull: true,
      fetchedAt: 0,
      mediaType: 'ova',
      airingStatus: 'finished_airing',
      episodes: 2,
      startDate: '2008-03-14',
      popularity: 14208,
      scoredBy: 21,
      listUsers: 194,
      listCounts: ListCounts(
        watching: 10,
        completed: 118,
        onHold: 6,
        dropped: 9,
        planned: 51,
      ),
      genres: ['Drama'],
    );
    const short = TitleDetails(
      malId: frierenId,
      name: 'Kaze no Todoku Machi',
      isFull: false,
      fetchedAt: 0,
      mediaType: 'tv',
      airingStatus: 'finished_airing',
      episodes: 12,
      score: 7.12,
      scoredBy: 21000,
      genres: ['Drama'],
    );
    const phone = Size(390 + Tokens.railWidth, 1700);
    for (final (name, page) in [
      ('few', const DetailPageData(details: few)),
      ('offline', DetailPageData(details: short, fetch: DetailFetch.offline)),
      ('loading', DetailPageData(details: short, fetch: DetailFetch.running)),
    ]) {
      await shot(name, page: page, size: const Size(1280, 1100));
      await shot('phone_$name', page: page, size: phone);
    }
    await shot(
      'phone_few_large',
      page: const DetailPageData(details: few),
      size: phone,
      textScale: 1.5,
    );
    await shot(
      'mid_window',
      page: onList,
      order: sampleWatchOrder,
      size: const Size(900, 2600),
    );
    await shot(
      'large_text',
      page: onList,
      order: sampleWatchOrder,
      textScale: 1.5,
      size: const Size(1280, 3200),
    );
    await shot(
      'phone_long',
      page: DetailPageData(details: longOne(), entry: frierenEntry),
      size: const Size(390 + Tokens.railWidth, 3200),
    );
    await shot(
      'phone_film',
      page: DetailPageData(details: film, entry: completedEntry),
      size: const Size(390 + Tokens.railWidth, 2200),
    );
  }, skip: folder == null);
}

extension on TitleDetails {
  TitleDetails copyWithForShots({
    required String name,
    required String otherName,
    required List<String> studios,
    required List<String> genres,
    required List<ThemeSong> openings,
    required List<ThemeSong> endings,
  }) => TitleDetails(
    malId: malId,
    name: name,
    otherName: otherName,
    englishName: englishName,
    japaneseName: japaneseName,
    synonyms: synonyms,
    isFull: true,
    fetchedAt: 0,
    mediaType: mediaType,
    airingStatus: airingStatus,
    episodes: episodes,
    startDate: startDate,
    endDate: endDate,
    season: season,
    seasonYear: seasonYear,
    broadcastDay: broadcastDay,
    broadcastTime: broadcastTime,
    secondsPerEpisode: secondsPerEpisode,
    source: source,
    rating: rating,
    studios: studios,
    genres: genres,
    synopsis: synopsis,
    background: background,
    score: score,
    rank: rank,
    popularity: popularity,
    listUsers: listUsers,
    listCounts: listCounts,
    scoredBy: scoredBy,
    openings: openings,
    endings: endings,
    pictures: pictures,
  );
}
