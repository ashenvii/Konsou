import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/components/picture_crop.dart';
import 'package:konsou/covers/cover_size.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/discover/found_title.dart';
import 'package:konsou/screens/search/search_results.dart';
import 'package:konsou/screens/watching/watching_lead.dart';
import 'package:konsou/shell/app_rail.dart';

import 'support/discover_rows.dart';
import 'support/library_rows.dart';
import 'support/phone_app.dart';
import 'support/render_png.dart';
import 'support/search_rows.dart';
import 'support/watching_rows.dart';

/// Renders a phone's quick panel over the Library, upright, on its side and on
/// the smallest phone, for each kind of title, over a bright and a dark cover
/// and in large text. Does nothing in `check`. Set KONSOU_SHOTS to an output
/// folder and run this file, with KONSOU_ART for real covers, 0.png and up.
void main() {
  final folder = Platform.environment['KONSOU_SHOTS'];
  final art = Platform.environment['KONSOU_ART'];

  const sizes = {
    'up': (Size(360, 780), EdgeInsets.only(top: 24, bottom: 16)),
    'side': (Size(780, 360), EdgeInsets.only(left: 28, top: 24, bottom: 16)),
    'small': (Size(320, 568), EdgeInsets.only(top: 24)),
  };

  LibraryRow over(
    String name, {
    EntryStatus status = EntryStatus.onHold,
    int watched = 6,
    int episodes = 24,
    int? score,
    bool linked = true,
  }) => buildRow(
    'a',
    name: name,
    malId: linked ? firstWatchingId : null,
    hasDetails: linked,
    status: status,
    episodes: linked ? episodes : null,
    episodesWatched: watched,
    airingStatus: 'finished_airing',
    mediaType: 'tv',
    startDate: '2022-04-01',
    malScore: 7.92,
    score: score,
  );

  final behind = buildAiringRow(
    'a',
    name: 'Dandadan',
    malId: firstWatchingId,
    aired: 7,
    watched: 5,
    ago: const Duration(days: 4, hours: 20),
    episodes: 12,
  );
  final long = over(
    'Is It Wrong to Try to Pick Up Girls in a Dungeon? Familia Myth, Second '
    'Season Part Two',
    score: 8,
  );
  final done = over(
    'Mushishi',
    status: EntryStatus.completed,
    watched: 26,
    episodes: 26,
    score: 9,
  );

  // the row, which cover it has and the text size
  final states = <String, (LibraryRow, int, double)>{
    'behind': (behind, 0, 1),
    'behind_b': (behind, 1, 1),
    'long': (long, 2, 1),
    'long_b': (long, 3, 1),
    'done': (done, 4, 1),
    'huge': (over('One Piece', watched: 1050, episodes: 1122, score: 10), 5, 1),
    'unlinked': (over('An old saved name', linked: false), 0, 1),
    'text13': (behind, 0, 1.3),
    'text13_long': (long, 2, 1.3),
    'text2': (behind, 0, 2),
    'text2_long': (long, 2, 2),
  };

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      // pictures decode off the test's clock
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 80)),
      );
      await tester.pump(const Duration(milliseconds: 300));
    }
  }

  Future<PhoneApp> pump(
    WidgetTester tester,
    String way,
    LibraryRow row, {
    int cover = 0,
    double textScale = 1,
  }) async {
    final (size, bars) = sizes[way]!;
    final file = art == null ? null : File('$art/$cover.png');
    PictureLook? look;
    if (file != null) {
      await tester.runAsync(() async => look = await PictureLook.read(file));
    }
    return pumpPhoneApp(
      tester,
      size: size,
      bars: bars,
      rows: [
        // the newest, so first in the list
        LibraryRow(
          current: row.current,
          entryIds: row.entryIds,
          addedAt: 99,
          changedAt: 99,
        ),
        ...buildWatchingRows().skip(1),
      ],
      found: searchRows,
      forYou: buildForYou(),
      lists: buildDiscoverLists(),
      saved: {'library.layout': 'list'},
      textScale: textScale,
      more: [
        if (file != null) ...[
          pictureLookProvider(file.path).overrideWith((ref) async => look),
          keptCoversProvider.overrideWithBuild(
            (ref, notifier) async => {
              for (final id in [
                for (var i = 0; i < 20; i++) firstWatchingId + i,
                for (final row in searchRows) ?row.malId,
                for (final shelf in buildForYou().shelves)
                  for (final row in shelf.rows) ?row.malId,
              ])
                for (final size in CoverSize.values) (id, size): file,
            },
          ),
        ],
      ],
    );
  }

  for (final way in sizes.keys) {
    for (final MapEntry(key: name, value: (row, cover, scale))
        in states.entries) {
      testWidgets('render $name $way', (tester) async {
        final app = await pump(
          tester,
          way,
          row,
          cover: cover,
          textScale: scale,
        );
        await tester.longPress(find.text(row.name).first);
        await settle(tester);
        await capturePng(tester, app.shot, '$folder/panel_${name}_$way.png');
      }, skip: folder == null);
    }

    for (final (name, path, title) in [
      ('discover', discoverPath, find.byType(FoundTitle)),
      ('watching', watchingPath, find.byType(WatchingLead)),
    ]) {
      testWidgets('render over $name $way', (tester) async {
        final app = await pump(tester, way, behind, cover: 1);
        app.router.go(path);
        await settle(tester);
        await tester.longPress(title.first);
        await settle(tester);
        await capturePng(tester, app.shot, '$folder/panel_${name}_$way.png');
      }, skip: folder == null);
    }

    testWidgets('render off the list $way', (tester) async {
      final app = await pump(tester, way, behind, cover: 3);
      await app.container.read(quickSearchProvider.notifier).open();
      await tester.pump();
      await tester.enterText(find.byType(EditableText), 'to');
      await settle(tester);
      final off = searchRows.firstWhere((row) => !row.onList).name;
      final found = find.descendant(
        of: find.byType(SearchResults),
        matching: find.text(off),
      );
      await tester.dragUntilVisible(
        found,
        find.byType(SearchResults),
        const Offset(0, -60),
      );
      await settle(tester);
      await tester.longPress(found.first);
      await settle(tester);
      await capturePng(tester, app.shot, '$folder/panel_off_$way.png');
    }, skip: folder == null);
  }
}
