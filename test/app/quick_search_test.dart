import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/mal/request_gate.dart';
import 'package:konsou/library/quick_search.dart';

import '../support/fake_google.dart';

import 'package:konsou/design/timings.dart';

Map<String, dynamic> _page(
  int id,
  String title, {
  String status = 'finished_airing',
}) => {
  'node': {
    'id': id,
    'title': title,
    'media_type': 'tv',
    'status': status,
    'num_episodes': 12,
    'start_date': '2023-09-29',
    'alternative_titles': <String, dynamic>{},
  },
};

void main() {
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;
  var requests = <Uri>[];

  QuickSearch search() => container.read(quickSearchProvider.notifier);
  QuickState state() => container.read(quickSearchProvider);

  Future<void> addEntry(
    String id,
    String name, {
    String status = 'watching',
    int? malId,
  }) async {
    final record = databases.record;
    await record
        .into(record.entry)
        .insert(
          EntryCompanion.insert(
            entryId: id,
            status: status,
            addedAt: 1,
            progressChangedAt: 1,
            name: Value(name),
          ),
        );
    if (malId == null) return;
    await record
        .into(record.entryReference)
        .insert(
          EntryReferenceCompanion.insert(
            entryId: id,
            provider: 'mal',
            providerId: malId,
          ),
        );
  }

  /// MAL answering every search with [all], a page at a time.
  Future<void> start(List<Map<String, dynamic>> all, {int code = 200}) async {
    folder = Directory.systemTemp.createTempSync('konsou_quick_search_test');
    databases = await openDatabases(folder);
    requests = [];
    final client = MockClient((request) async {
      requests.add(request.url);
      final offset = int.parse(request.url.queryParameters['offset'] ?? '0');
      final limit = int.parse(request.url.queryParameters['limit']!);
      return http.Response(
        jsonEncode({'data': all.skip(offset).take(limit).toList()}),
        code,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final services = Services(
      databases: databases,
      keys: const Keys(
        malClientId: 'mal',
        googleClientId: '',
        googleClientSecret: '',
      ),
      coversFolder: Directory('${folder.path}/covers'),
      client: client,
      tokenStore: MemoryTokenStore(),
      openBrowser: (_) async {},
      gate: RequestGate(gap: Duration.zero),
    );
    container = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
  }

  // the pause before the online search, and the search itself
  Future<void> settle() => Future<void>.delayed(
    Timings.searchDebounce + const Duration(milliseconds: 400),
  );

  tearDown(() async {
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  test('opens on the recent entries', () async {
    await start([]);
    for (var i = 0; i < 7; i++) {
      await addEntry('e$i', 'Title $i');
    }
    await search().open();
    expect(state().open, isTrue);
    expect(state().recent, hasLength(5));
    expect(state().rows, hasLength(5));
  });

  test('a warmed search opens with its recent rows already in', () async {
    await start([]);
    for (var i = 0; i < 3; i++) {
      await addEntry('e$i', 'Title $i');
    }
    await search().warm();
    final opening = search().open();
    // no await: the rows are there on the first frame of the panel
    expect(state().open, isTrue);
    expect(state().recent, hasLength(3));
    await opening;
  });

  test(
    'an entry added while it was closed shows once it has settled',
    () async {
      await start([]);
      await addEntry('a', 'Title a');
      await search().open();
      search().close();
      await addEntry('b', 'Title b');
      final opening = search().open();
      expect(state().recent, hasLength(1));
      await opening;
      expect(state().recent, hasLength(2));
    },
  );

  test('closing while it settles reads nothing and stays closed', () async {
    await start([]);
    await addEntry('a', 'Title a');
    await search().open();
    search().close();
    final opening = search().open();
    search().close();
    await opening;
    expect(state().open, isFalse);
    expect(state().recent, isEmpty);
  });

  test('words typed while it settles still get their rows', () async {
    await start([]);
    await addEntry('a', 'Bleach');
    await search().open();
    search().close();
    final opening = search().open();
    search().setQuery('bleach');
    expect(state().mine, hasLength(1));
    await opening;
    expect(state().mine, hasLength(1));
    expect(state().query, 'bleach');
  });

  test(
    'the list and online rank together, and online never repeats it',
    () async {
      await start([_page(1, 'Frieren'), _page(2, 'Frieren Recap')]);
      await addEntry('a', 'Frieren', malId: 1);
      await search().open();
      search().setQuery('frieren');
      // the list answers at once, before the online search has run
      expect(state().mine.map((row) => row.name), ['Frieren']);
      expect(state().searching, isTrue);
      await settle();
      expect(state().searching, isFalse);
      expect(state().online.map((row) => row.name), ['Frieren Recap']);
      expect(state().rows.map((row) => row.name), ['Frieren', 'Frieren Recap']);
    },
  );

  test('a page MAL repeats shows once', () async {
    await start([_page(5, 'Oshi no Ko'), _page(5, 'Oshi no Ko')]);
    await search().open();
    search().setQuery('oshi no');
    await settle();
    expect(state().online, hasLength(1));
    expect(state().rows, hasLength(1));
  });

  test('the online results show even when the list matches', () async {
    await start([_page(5, 'Oshi no Ko Season 2')]);
    await addEntry('a', 'Oshi no Ko');
    await search().open();
    search().setQuery('oshi no');
    await settle();
    expect(state().mine, hasLength(1));
    expect(state().online, hasLength(1));
  });

  test('a short search stays on the list and never asks online', () async {
    await start([_page(1, 'Ab')]);
    await addEntry('a', 'Abc');
    await search().open();
    search().setQuery('ab');
    await settle();
    expect(requests, isEmpty);
    expect(state().searching, isFalse);
  });

  test('a search shows the best ten and asks online once', () async {
    await start([for (var i = 1; i <= 27; i++) _page(i, 'Frieren $i')]);
    await search().open();
    search().setQuery('frieren');
    await settle();
    expect(requests, hasLength(1));
    expect(requests.single.queryParameters['limit'], '$quickFetch');
    expect(state().rows, hasLength(quickLimit));
  });

  test('rows already on the list do not leave the panel short', () async {
    await start([for (var i = 1; i <= 14; i++) _page(i, 'Frieren $i')]);
    for (var i = 1; i <= 6; i++) {
      await addEntry('e$i', 'Frieren $i');
    }
    await search().open();
    search().setQuery('frieren');
    await settle();
    // six on the list and the rest from online: still ten rows
    expect(state().rows, hasLength(quickLimit));
  });

  test('the arrow keys stop at the first and last row', () async {
    await start([for (var i = 1; i <= 27; i++) _page(i, 'Frieren $i')]);
    await search().open();
    search().setQuery('frieren');
    await settle();
    search().moveFocus(100);
    expect(state().focus, quickLimit - 1);
    search().moveFocus(-100);
    expect(state().focus, 0);
  });

  test('ticking a title not on the list adds it as Completed', () async {
    await start([_page(7, 'Frieren Recap')]);
    await search().open();
    search().setQuery('frieren');
    await settle();
    await search().toggleComplete(state().online.single);
    final record = databases.record;
    final entries = await record.select(record.entry).get();
    expect(
      (entries.single.status, entries.single.episodesWatched),
      ('completed', 12),
    );
    // it moved from the online group to the list
    expect(state().online, isEmpty);
    expect(state().mine.single.completed, isTrue);
  });

  test('a title still airing is not added as Completed', () async {
    await start([_page(8, 'Frieren Next', status: 'currently_airing')]);
    await search().open();
    search().setQuery('frieren');
    await settle();
    await search().toggleComplete(state().online.single);
    final record = databases.record;
    expect(await record.select(record.entry).get(), isEmpty);
    expect(state().online, hasLength(1));
  });

  test('an older word answered late never replaces the newer one', () async {
    await start([_page(1, 'Bleach'), _page(2, 'Naruto')]);
    await search().open();
    search().setQuery('bleach');
    // typed over before the pause ends
    await Future<void>.delayed(const Duration(milliseconds: 100));
    search().setQuery('naruto');
    await settle();
    expect(state().query, 'naruto');
    expect(requests, hasLength(1));
    expect(requests.single.queryParameters['q'], 'naruto');
  });

  test('closing while a search runs leaves it closed and empty', () async {
    await start([_page(1, 'Bleach')]);
    await search().open();
    search().setQuery('bleach');
    await Future<void>.delayed(Timings.searchDebounce);
    search().close();
    await settle();
    expect(state().open, isFalse);
    expect(state().online, isEmpty);
    expect(state().query, isEmpty);
  });

  test('when MAL cannot be reached the list rows still show', () async {
    await start([], code: 500);
    await addEntry('a', 'Bleach');
    await search().open();
    search().setQuery('bleach');
    await settle();
    expect(state().failed, isTrue);
    expect(state().searching, isFalse);
    expect(state().rows.map((row) => row.name), ['Bleach']);
  });

  test('Escape closes the panel first, then the search', () async {
    await start([]);
    await search().open();
    var closed = 0;
    void closeMenu() => closed++;
    search().menuChanged(true, closeMenu);
    expect(search().menuOpen, isTrue);
    search().escape();
    expect(closed, 1);
    expect(state().open, isTrue);
    search().menuChanged(false, closeMenu);
    await settle();
    search().escape();
    expect(state().open, isFalse);
  });

  test('the same title ticked twice goes back to what it was', () async {
    await start([]);
    await addEntry('a', 'Bleach');
    await search().open();
    search().setQuery('bleach');
    await settle();
    await search().toggleComplete(state().mine.single);
    expect(state().mine.single.completed, isTrue);
    await search().toggleComplete(state().mine.single);
    expect(state().mine.single.completed, isFalse);
  });

  test('closing clears the search', () async {
    await start([]);
    await search().open();
    search().setQuery('frieren');
    search().close();
    expect(state().open, isFalse);
    expect(state().query, isEmpty);
  });
}
