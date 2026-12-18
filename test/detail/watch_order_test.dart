import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/title_language.dart';

import '../support/detail_rows.dart';
import '../support/temp_databases.dart';

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  Future<WatchOrder> load(int malId) =>
      loadWatchOrder(databases, malId, TitleLanguage.romaji);

  // S1 (1), S2 (2), S3 (3) in a chain, a movie (10) between S2 and S3 that is
  // a side story of S1
  Future<void> addChain() async {
    await addTitle(
      databases,
      1,
      '2019-01-01',
      relations: [relate(2, 'sequel'), relate(10, 'side_story')],
    );
    await addTitle(
      databases,
      2,
      '2020-01-01',
      episodes: 24,
      relations: [relate(1, 'prequel'), relate(3, 'sequel')],
    );
    await addTitle(
      databases,
      3,
      null,
      airing: 'not_yet_aired',
      episodes: 0,
      relations: [relate(2, 'prequel')],
    );
    await addTitle(
      databases,
      10,
      '2020-06-01',
      type: 'movie',
      episodes: 1,
      relations: [relate(1, 'parent_story')],
    );
  }

  test(
    'a title known only from a search shows as loading its details',
    () async {
      await addStory(databases, sequel: Sequel.searched);
      final order = await load(1);

      final sequel = order.rows.firstWhere((row) => row.malId == 2);
      expect(sequel.isLoadingDetails, isTrue);
    },
  );

  test('stories in release order, each extra by its own date', () async {
    await addChain();
    final order = await load(2);

    expect([for (final row in order.rows) row.malId], [1, 2, 10, 3]);
    expect(
      [for (final row in order.rows) row.isExtra],
      [false, false, true, false],
    );
    expect(order.rows[1].isOpenTitle, isTrue);
    expect(order.rows[2].mediaType, 'movie');
    expect(order.rows[0].name, 'Title 1');
    expect(order.rows[0].startDate, '2019-01-01');
  });

  test("carries MAL's score, none where MAL gives none", () async {
    await addStory(databases, score: 8.5);
    final order = await load(1);

    expect([for (final row in order.rows) row.malScore], [8.5, null]);
  });

  test('keeps only the sequels both titles confirm', () async {
    await addChain();
    // a one-sided sequel claim is not a story link
    await addTitle(
      databases,
      4,
      '2021-01-01',
      airing: 'currently_airing',
      relations: [relate(2, 'sequel'), relate(1, 'prequel')],
    );
    final order = await load(1);

    expect(order.sequels[1], [2]);
    expect(order.sequels[2], [3]);
    expect(order.sequels[4], isNull);
  });

  test('a series on the air counts the episodes out so far', () async {
    await addTitle(
      databases,
      1,
      '2019-01-04',
      relations: [relate(2, 'sequel')],
    );
    await addTitle(
      databases,
      2,
      '2020-01-03',
      airing: 'currently_airing',
      episodes: 24,
      relations: [relate(1, 'prequel')],
    );
    final order = await load(1);

    // weekly since 2020, so every episode is out by now
    expect([for (final row in order.rows) row.airedEpisodes], [null, 24]);
    expect([for (final row in order.rows) row.isAiring], [false, true]);
  });

  test('a title not aired yet says so and has no episode count', () async {
    await addChain();
    final upcoming = (await load(1)).rows.last;

    expect(upcoming.malId, 3);
    expect(upcoming.isNotAired, isTrue);
    expect(upcoming.episodes, isNull);
    expect(upcoming.startDate, isNull);
  });

  test('carries the status and progress of titles on the list', () async {
    await addChain();
    await addEntry(
      databases,
      'e1',
      malId: 1,
      status: 'completed',
      watched: 12,
      changedAt: 5,
    );
    await addEntry(databases, 'e2', malId: 2, watched: 5, changedAt: 5);
    final order = await load(1);

    final first = order.rows[0];
    expect(
      (first.entryId, first.status, first.episodesWatched),
      ('e1', EntryStatus.completed, 12),
    );
    expect(order.rows[1].status, EntryStatus.watching);
    expect(order.rows[2].entryId, isNull);
    expect(order.rows[2].status, isNull);
  });

  test('the summary counts titles on the list and episodes watched', () async {
    await addChain();
    await addEntry(
      databases,
      'e1',
      malId: 1,
      status: 'rewatching',
      watched: 2,
      changedAt: 5,
    );
    await addEntry(databases, 'e2', malId: 2, watched: 5, changedAt: 5);
    final order = await load(1);

    expect((order.onList, order.rows.length), (2, 4));
    // a rewatch has seen all 12 of S1
    expect((order.episodesWatched, order.episodesTotal), (17, 37));
  });

  test('of two entries on one page, the one changed last shows', () async {
    await addChain();
    await addEntry(databases, 'old', malId: 1, status: 'dropped', changedAt: 5);
    await addEntry(databases, 'new', malId: 1, changedAt: 9);

    expect((await load(1)).rows.first.entryId, 'new');
  });

  test('a title with no franchise has no watch order', () async {
    await addTitle(databases, 1, '2019-01-01');
    await addTitle(databases, 2, '2020-01-01');

    expect((await load(1)).rows, isEmpty);
    expect((await load(404)).rows, isEmpty);
  });

  test('a related title not fetched yet shows as loading details', () async {
    await addTitle(
      databases,
      1,
      '2019-01-01',
      relations: [
        relate(
          2,
          'sequel',
          node: {
            'title': 'Season 2',
            'media_type': 'tv',
            'start_date': '2020-01-01',
            'num_episodes': 13,
            'status': 'not_yet_aired',
          },
        ),
        relate(10, 'side_story', node: {'title': 'The OVA'}),
        relate(20, 'spin_off', node: {'title': 'Spin-off'}),
        relate(30, 'side_story', node: {'title': 'Gone'}),
      ],
    );
    await addGonePage(
      databases,
      30,
      checkedAt: DateTime.now().millisecondsSinceEpoch,
    );
    final order = await load(1);

    // the undated OVA goes last
    expect([for (final row in order.rows) row.malId], [1, 2, 10]);
    final sequel = order.rows[1];
    expect(sequel.isLoadingDetails, isTrue);
    expect(
      (sequel.name, sequel.isExtra, sequel.episodes, sequel.isNotAired),
      ('Season 2', false, 13, true),
    );
    expect(order.rows[2].isExtra, isTrue);
    expect(order.rows.first.isLoadingDetails, isFalse);
  });

  test('an extra does not pull in its own sequels', () async {
    await addChain();
    await addTitle(
      databases,
      11,
      '2020-07-01',
      type: 'ova',
      relations: [relate(1, 'parent_story'), relate(99, 'sequel')],
    );

    expect(
      [for (final row in (await load(1)).rows) row.malId],
      [1, 2, 10, 11, 3],
    );
  });

  test('names follow the title language', () async {
    await addStory(databases, english: 'English One');
    final order = await loadWatchOrder(databases, 1, TitleLanguage.english);

    expect(
      [for (final row in order.rows) row.name],
      ['English One', 'Title 2'],
    );
  });

  test('a row given another entry or taken off the list is the same title', () {
    final row = WatchOrderRow(
      malId: 5,
      name: 'Title 5',
      isExtra: true,
      isOpenTitle: true,
      isAiring: true,
      nextEpisode: DateTime(2026, 12, 20),
      episodes: 12,
      entryId: 'e5',
      status: EntryStatus.watching,
      episodesWatched: 3,
      score: 8,
    );
    for (final copy in [
      WatchOrderRow.withEntry(
        row,
        entryId: 'e6',
        status: EntryStatus.onHold,
        episodesWatched: 4,
        score: 9,
      ),
      WatchOrderRow.withEntry(row),
    ]) {
      expect(
        (
          copy.malId,
          copy.name,
          copy.isExtra,
          copy.isOpenTitle,
          copy.isAiring,
          copy.nextEpisode,
          copy.episodes,
        ),
        (5, 'Title 5', true, true, true, DateTime(2026, 12, 20), 12),
      );
    }
    final pressed = WatchOrderRow.withEntry(
      row,
      entryId: 'e6',
      status: EntryStatus.onHold,
      episodesWatched: 4,
      score: 9,
    );
    expect(
      (pressed.entryId, pressed.status, pressed.episodesWatched, pressed.score),
      ('e6', EntryStatus.onHold, 4, 9),
    );
    final off = WatchOrderRow.withEntry(row);
    expect(
      (off.entryId, off.status, off.episodesWatched, off.score),
      (null, null, 0, null),
    );
  });
}
