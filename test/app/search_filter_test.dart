import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/detail/streamer_mode.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/mal/request_gate.dart';

import '../support/detail_rows.dart';
import '../support/test_services.dart';

/// A phone's search by filters alone, against a MAL with lists of its own.
void main() {
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;
  final requests = <Uri>[];
  var clock = DateTime(2026, 12, 27);
  var isDown = false;
  var isBroken = false;

  QuickSearch search() => container.read(quickSearchProvider.notifier);
  QuickState state() => container.read(quickSearchProvider);
  List<String> names() => [for (final row in state().rows) row.name];

  const none = LibraryFilter();
  final action = none.toggle(FilterField.genre, 'Action');

  // title [id] of MAL's list of 1,200, the most popular first; every
  // hundredth is an action title
  Map<String, dynamic> page(int id) => {
    'id': id,
    'title': 'Title $id',
    'nsfw': id == 200 ? 'black' : 'white',
    'source': 'manga',
    'media_type': id.isEven ? 'tv' : 'movie',
    'num_list_users': 5000 - id,
    'mean': 5 + id % 5,
    'status': 'finished_airing',
    'num_episodes': 12,
    'start_season': {'year': id == 7 ? 1999 : 2024, 'season': 'spring'},
    'start_date': '2024-04-0${1 + id % 9}',
    'genres': [
      {'name': id % 100 == 0 ? 'Action' : 'Drama'},
    ],
    'studios': [
      {'name': id % 50 == 0 ? 'Liked' : 'Other'},
    ],
  };

  Future<void> start({int titles = 1200}) async {
    folder = Directory.systemTemp.createTempSync('konsou_search_filter_test');
    databases = await openDatabases(folder);
    requests.clear();
    isDown = false;
    isBroken = false;
    final client = MockClient((request) async {
      requests.add(request.url);
      if (isDown) return http.Response('', 500);
      if (isBroken) {
        const wrong = '{"data": [{"node": {"id": 1, "num_episodes": "x"}}]}';
        return http.Response(wrong, 200);
      }
      final query = request.url.queryParameters;
      final offset = int.parse(query['offset'] ?? '0');
      final limit = int.parse(query['limit']!);
      final count = request.url.path.contains('/season/') ? 10 : titles;
      final nodes = [
        for (var id = offset + 1; id <= count && id <= offset + limit; id++)
          {'node': page(id)},
      ];
      return http.Response(jsonEncode({'data': nodes}), 200);
    });
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          buildServices(
            databases,
            folder,
            client: client,
            gate: RequestGate(
              gap: Duration.zero,
              now: () => clock,
              wait: (wait) async => clock = clock.add(wait),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> settle() async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    while (state().searching || state().looking) {
      await Future<void>.delayed(const Duration(milliseconds: 10));
    }
  }

  setUp(() => TouchTarget.debugForce = true);
  tearDown(() async {
    TouchTarget.debugForce = null;
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  test('a filter alone goes through MAL\'s list, part after part, until it '
      'ends', () async {
    await start();
    await search().open();
    search().setFilter(action);
    expect(state().rows, isEmpty);
    expect(state().searching, isTrue);
    await settle();
    expect(names(), [for (var id = 100; id <= 1200; id += 100) 'Title $id']);
    expect(state().lookedAt, 1200);
    expect(state().canLookFurther, isFalse);
    expect(
      [for (final uri in requests) uri.queryParameters['offset'] ?? '0'],
      ['0', '500', '1000'],
    );
    expect(requests.first.path, '/v2/anime/ranking');
    expect(requests.first.queryParameters['ranking_type'], 'bypopularity');
  });

  test('enough titles stop it, and Look further goes on from there', () async {
    await start(titles: 9000);
    await search().open();
    // every second title, so one part is more than enough
    search().setFilter(QuickFilter.tv.press(none));
    await settle();
    expect(requests, hasLength(1));
    expect(state().rows, hasLength(250));
    expect(state().canLookFurther, isTrue);
    final before = names();
    search().lookFurther();
    expect(state().looking, isTrue);
    await settle();
    expect(requests, hasLength(2));
    // what is on screen stays where it is
    expect(names().take(before.length), before);
    // the same titles, narrowed again, are not asked for twice
    search().setFilter(QuickFilter.movie.press(state().filter));
    expect(state().rows, hasLength(500));
    await settle();
    expect(requests, hasLength(2));
  });

  test('a rare find stops after 3,000 titles until asked to go on', () async {
    await start(titles: 9000);
    await search().open();
    final rare = none.withRange(
      FilterField.year,
      const FilterRange(from: 1990, to: 1999),
    );
    search().setFilter(rare);
    await settle();
    expect(state().rows, isEmpty);
    expect(state().lookedAt, 3000);
    search().lookFurther();
    await settle();
    expect(state().lookedAt, 6000);
  });

  test('taking the filters off goes back to the recent titles and drops the '
      'answer on its way', () async {
    await start();
    await search().open();
    search().setFilter(action);
    search().setFilter(none);
    expect(state().searching, isFalse);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(state().rows, isEmpty);
    expect(state().asking, isFalse);
  });

  test('an order by itself asks too, a season under its name', () async {
    await start();
    await search().open();
    search().setOrder(SearchOrder.newest);
    await settle();
    // the mock gives every season the same ten, all of spring 2024
    expect(requests.first.path, startsWith('/v2/anime/season/'));
    final first = state().rows.first;
    expect(first.under, 'Spring 2024');
    // the one that began in 1999 only went on in it
    expect(names(), isNot(contains('Title 7')));
    expect(first.page!.startDate, '2024-04-09');
  });

  test('a title found by filters is saved once it is added, and stays in its '
      'place', () async {
    await start();
    await search().open();
    search().setFilter(action);
    await settle();
    Future<int> countSaved() async =>
        (await databases.details.select(databases.details.detail).get()).length;
    expect(await countSaved(), 0);
    final before = names();
    await search().setStatus(state().rows[2], EntryStatus.planned);
    expect(await countSaved(), 1);
    expect(names(), before);
    expect(state().rows[2].onList, isTrue);
  });

  test('your own titles stand first, filled in from MAL\'s answer', () async {
    await start();
    await addEntry(databases, 'a', malId: 300, name: 'Mine');
    await search().open();
    search().setFilter(action.toggle(FilterField.popularity, 'Under 10,000'));
    await settle();
    expect(state().rows.first.entryId, 'a');
    expect(state().listed, 1);
    expect(names(), isNot(contains('Title 300')));
  });

  test(
    'In a franchise you have finds the saved parts and asks nothing',
    () async {
      await start();
      // the first is on the list, its sequel is not
      await addStory(databases);
      await addEntry(databases, 'a', malId: 1);
      await search().open();
      search().setFilter(none.toggle(FilterField.forYou, inYourFranchise));
      await settle();
      expect(requests, isEmpty);
      expect(state().rows.single.malId, 2);
    },
  );

  test('a studio rated high is known from the list\'s scores', () async {
    await start();
    for (final id in ['a', 'b', 'c']) {
      await addTitle(databases, id.codeUnitAt(0) + 5000, '2020-01-01');
    }
    for (final id in ['a', 'b', 'c']) {
      await addEntry(
        databases,
        id,
        malId: id.codeUnitAt(0) + 5000,
        score: 9,
        json: jsonEncode({
          'id': id.codeUnitAt(0) + 5000,
          'title': id,
          'studios': [
            {'name': 'Liked'},
          ],
        }),
      );
    }
    await search().open();
    search().setFilter(none.toggle(FilterField.forYou, byLikedStudio));
    await settle();
    final found = [
      for (final row in state().rows)
        if (!row.onList) row.malId,
    ];
    expect(found.take(3), [50, 100, 150]);
  });

  test('MAL out of reach says so, and another filter or Try again asks '
      'again', () async {
    await start();
    await search().open();
    isDown = true;
    search().setFilter(action);
    await settle();
    expect(state().failed, isTrue);
    expect(state().searching, isFalse);
    search().lookFurther();
    await settle();
    expect(state().failed, isTrue);

    isDown = false;
    clock = clock.add(const Duration(hours: 1));
    // the same list of MAL's as before
    search().setFilter(QuickFilter.tv.press(action));
    await settle();
    expect(state().failed, isFalse);
    expect(names(), hasLength(12));
  });

  test('a later part that fails leaves the rows and the way on', () async {
    await start(titles: 9000);
    await search().open();
    search().setFilter(QuickFilter.tv.press(none));
    await settle();
    isDown = true;
    search().lookFurther();
    await settle();
    expect(state().failed, isTrue);
    expect(state().rows, hasLength(250));
    expect(state().canLookFurther, isTrue);
    isDown = false;
    clock = clock.add(const Duration(hours: 1));
    search().lookFurther();
    await settle();
    expect(state().failed, isFalse);
    expect(state().rows, hasLength(500));
  });

  test('an answer that cannot be read ends as a failure', () async {
    await start();
    await search().open();
    isBroken = true;
    search().setFilter(action);
    await settle();
    expect(state().failed, isTrue);
    expect(state().searching, isFalse);
  });

  test('Streamer mode hides an adult title that is not saved', () async {
    await start();
    await databases.record.writeSetting(streamerModeKey, 'true', 1);
    await container.read(hiddenTitlesProvider.future);
    await search().open();
    search().setFilter(action);
    await settle();
    expect(names(), contains('Title 200'));
    expect(container.read(hiddenTitlesProvider).value, {200});
  });

  test('a title of yours with few facts saved is filled in from any part of '
      'the answer', () async {
    await start();
    await addEntry(
      databases,
      'a',
      malId: 700,
      name: 'Mine',
      json: jsonEncode({
        'id': 700,
        'title': 'Mine',
        'genres': [
          {'name': 'Action'},
        ],
      }),
    );
    await search().open();
    search().setFilter(action.toggle(FilterField.source, 'Manga'));
    await settle();
    expect(state().listed, 1);
    expect(state().rows.first.entryId, 'a');
  });

  test('a title added under a season leaves it with the next search', () async {
    await start();
    await search().open();
    search().setOrder(SearchOrder.newest);
    await settle();
    final row = state().rows.first;
    expect(row.under, isNotNull);
    await search().setStatus(row, EntryStatus.planned);
    search()
      ..setFilter(none.toggle(FilterField.genre, 'Drama'))
      ..setOrder(SearchOrder.top);
    await settle();
    final added = state().rows.firstWhere((each) => each.malId == row.malId);
    expect(added.under, isNull);
    expect(added.keptKey, isNull);
  });

  test(
    'a space typed in the empty field keeps what was looked through',
    () async {
      await start(titles: 9000);
      await search().open();
      search().setFilter(QuickFilter.tv.press(none));
      await settle();
      search().setQuery(' ');
      await settle();
      expect(requests, hasLength(1));
      expect(state().lookedAt, 500);
    },
  );

  test('a slider waits before it goes further through the same list', () async {
    await start(titles: 9000);
    await search().open();
    search().setFilter(QuickFilter.tv.press(none));
    await settle();
    for (var from = 1990; from < 1999; from++) {
      search().setFilter(
        none.withRange(FilterField.year, FilterRange(from: from, to: 1999)),
        wait: const Duration(milliseconds: 60),
      );
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    expect(requests, hasLength(1));
    await Future<void>.delayed(const Duration(milliseconds: 80));
    await settle();
    expect(state().lookedAt, 3500);
  });

  test('clearing takes the order off with the filters', () async {
    await start();
    await search().open();
    search().setFilter(action);
    search().setOrder(SearchOrder.score);
    search().clearFilters();
    expect(state().asking, isFalse);
    expect(state().order, SearchOrder.top);
  });
}
