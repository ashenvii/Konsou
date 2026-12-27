import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/discover_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/discover/shelf.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/mal/saved_list.dart';

import '../support/detail_rows.dart';
import '../support/test_services.dart';

const _allTime = RankedSource('all');

Map<String, dynamic> _title(
  int id, {
  String? nsfw,
  int? fallOf,
  List<String> studios = const [],
}) => {
  'id': id,
  'title': 'Title $id',
  'media_type': 'tv',
  'status': 'finished_airing',
  'nsfw': ?nsfw,
  if (fallOf != null) 'start_season': {'year': fallOf, 'season': 'fall'},
  'studios': [
    for (final name in studios) {'name': name},
  ],
};

void main() {
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;

  // what MAL has: ranked lists by name, a season, and full pages by id
  var ranked = <String, List<Map<String, dynamic>>>{};
  var season = <Map<String, dynamic>>[];
  var pages = <int, Map<String, dynamic>>{};
  var isDown = false;
  final asked = <Uri>[];

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_discover');
    databases = await openDatabases(folder);
    ranked = {};
    season = [];
    pages = {};
    isDown = false;
    asked.clear();
    final client = MockClient((request) async {
      asked.add(request.url);
      if (isDown) return http.Response('', 500);
      final path = request.url.pathSegments;
      final Object? body;
      if (path.last == 'ranking' || path.contains('season')) {
        final titles = path.last == 'ranking'
            ? ranked[request.url.queryParameters['ranking_type']] ?? const []
            : season;
        body = {
          'data': [
            for (final title in titles) {'node': title},
          ],
        };
      } else {
        body = pages[int.parse(path.last)];
      }
      return http.Response(
        jsonEncode(body),
        body == null ? 404 : 200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          buildServices(databases, folder, client: client),
        ),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  Future<MalListState> open(SearchSource source) async {
    final list = malListProvider(source);
    await container.read(list.notifier).settled;
    return container.read(list);
  }

  List<int?> ids(MalListState list) => [
    for (final row in list.rows!) row.malId,
  ];

  group('a list', () {
    test('shows what MAL ranks and keeps it on the device', () async {
      ranked['all'] = [_title(3), _title(1), _title(3)];
      final list = await open(_allTime);
      // MAL named one twice
      expect(ids(list), [3, 1]);
      expect((list.asking, list.failed), (false, false));
      expect(
        (await readSavedList(databases.details, 'all'))!.titles,
        hasLength(3),
      );
    });

    test('leaves adult titles out', () async {
      ranked['all'] = [
        _title(1, nsfw: 'black'),
        _title(2, nsfw: 'gray'),
        _title(3, nsfw: 'white'),
      ];
      expect(ids(await open(_allTime)), [2, 3]);
    });

    test('saved less than 12 hours ago, it asks MAL nothing', () async {
      await saveList(databases.details, 'all', [
        _title(7),
      ], now: DateTime.now().subtract(const Duration(hours: 11)));
      expect(ids(await open(_allTime)), [7]);
      expect(asked, isEmpty);
    });

    test('an older one is asked for again', () async {
      await saveList(databases.details, 'all', [
        _title(7),
      ], now: DateTime.now().subtract(const Duration(hours: 13)));
      ranked['all'] = [_title(8)];
      expect(ids(await open(_allTime)), [8]);
      expect(asked, hasLength(1));
    });

    test('with MAL out of reach the saved one stays and says so, and the '
        'next look asks again', () async {
      await saveList(databases.details, 'all', [
        _title(7),
      ], now: DateTime.now().subtract(const Duration(days: 2)));
      isDown = true;
      final list = await open(_allTime);
      expect(ids(list), [7]);
      expect(list.failed, isTrue);

      isDown = false;
      ranked['all'] = [_title(8)];
      await container.read(malListProvider(_allTime).notifier).refresh();
      final again = container.read(malListProvider(_allTime));
      expect(ids(again), [8]);
      expect(again.failed, isFalse);
    });

    test('a season leaves out what began before it', () async {
      season = [_title(1, fallOf: 2012), _title(2, fallOf: 2026)];
      expect(ids(await open(const SeasonSource([(year: 2026, quarter: 3)]))), [
        2,
      ]);
    });
  });

  group('For you', () {
    Future<ForYouState> openForYou() async {
      await container.read(forYouProvider.notifier).open();
      return container.read(forYouProvider);
    }

    Map<String, dynamic> recommending(int id, List<int> others) => {
      ..._title(id),
      'recommendations': [
        for (final other in others)
          {
            'node': {'id': other, 'title': 'Title $other'},
            'num_recommendations': 100 - other,
          },
      ],
    };

    test('an empty list shows only what most people watch', () async {
      ranked[popularRanking] = [for (var i = 1; i < 5; i++) _title(i)];
      final state = await openForYou();
      expect(state.knowsYou, isFalse);
      expect(state.asking, isFalse);
      expect(state.shelves.single, isA<PopularShelf>());
      expect(state.shelves.single.rows, hasLength(4));
    });

    test('begins from a title scored high, and shows no title twice nor one '
        'on the list', () async {
      await addEntry(databases, 'e1', malId: 1, status: 'completed', score: 9);
      await addEntry(databases, 'e2', malId: 2, name: 'On the list');
      pages[1] = recommending(1, [2, 10, 11, 12]);
      ranked[popularRanking] = [_title(1), _title(10), _title(20)];
      final state = await openForYou();
      expect(state.knowsYou, isTrue);
      final [after as AfterShelf, popular] = state.shelves;
      expect(after.liked.malId, 1);
      expect([for (final row in after.rows) row.malId], [10, 11, 12]);
      expect(after.users[10], '90 users');
      expect([for (final row in popular.rows) row.malId], [20]);
    });

    test('a title with too few recommendations gets no shelf', () async {
      await addEntry(databases, 'e1', malId: 1, status: 'completed', score: 9);
      pages[1] = recommending(1, [10, 11]);
      ranked[popularRanking] = [_title(20)];
      expect((await openForYou()).shelves.single, isA<PopularShelf>());
    });

    test('has a shelf for studios the user rates high', () async {
      for (final id in [1, 2, 3]) {
        await addEntry(
          databases,
          'e$id',
          malId: id,
          status: 'completed',
          score: 9,
          json: jsonEncode({
            ..._title(id, studios: ['Bones']),
            'related_anime': <Object>[],
          }),
        );
        pages[id] = recommending(id, []);
      }
      ranked[popularRanking] = [
        for (var i = 20; i < 24; i++) _title(i, studios: ['Bones']),
        _title(30, studios: ['Madhouse']),
      ];
      final [studios, popular] = (await openForYou()).shelves;
      expect((studios as StudioShelf).studios, {'Bones'});
      expect([for (final row in studios.rows) row.malId], [20, 21, 22, 23]);
      expect([for (final row in popular.rows) row.malId], [30]);
    });

    test('with MAL out of reach it says so', () async {
      isDown = true;
      final state = await openForYou();
      expect((state.failed, state.asking), (true, false));
      expect(state.shelves, isEmpty);
    });
  });

  test(
    'a title added from a list is on the list with its page saved',
    () async {
      ranked['all'] = [_title(3)];
      final list = await open(_allTime);
      await container
          .read(foundTitlesProvider.notifier)
          .add(list.rows!.single, EntryStatus.planned);
      final record = databases.record;
      final entry = await record.select(record.entry).getSingle();
      expect(entry.status, EntryStatus.planned.value);
      final details = databases.details;
      final page = await details.select(details.detail).getSingle();
      expect(page.providerId, 3);
    },
  );
}
