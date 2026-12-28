import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/search/entry_search.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/search_filter.dart';

import 'package:konsou/design/timings.dart';

import '../support/detail_rows.dart';
import '../support/test_services.dart';

Map<String, dynamic> _page(
  int id,
  String title, {
  String status = 'finished_airing',
  String type = 'tv',
}) => {
  'node': {
    'id': id,
    'title': title,
    'media_type': type,
    'status': status,
    'num_episodes': 12,
    'start_date': '2023-09-29',
    'alternative_titles': <String, dynamic>{},
  },
};

/// Holds armed list reads until the test lets them go, oldest first.
class _Hold {
  Completer<void>? _entered;
  final _held = <Completer<void>>[];

  /// Arms the next call; the future completes when that call has read.
  Future<void> next() {
    _entered = Completer<void>();
    return _entered!.future;
  }

  void let() => _held.removeAt(0).complete();
}

/// An entry search whose list reads [_Hold] can stop.
class _HeldSearch extends EntrySearch {
  _HeldSearch(super.databases, this.hold);

  final _Hold hold;

  @override
  Future<List<int>> dropListed(List<int> malIds) async {
    final result = await super.dropListed(malIds);
    final entered = hold._entered;
    if (entered == null) return result;
    hold._entered = null;
    final release = Completer<void>();
    hold._held.add(release);
    entered.complete();
    await release.future;
    return result;
  }
}

// one function for every use, so closing finds the menu it opened
void _closeMenu() {}

void main() {
  late Directory folder;
  late _Hold hold;
  late Databases databases;
  late ProviderContainer container;
  var requests = <Uri>[];

  QuickSearch search() => container.read(quickSearchProvider.notifier);
  QuickState state() => container.read(quickSearchProvider);

  /// MAL answering every search with [all], a page at a time.
  Future<void> start(
    List<Map<String, dynamic>> all, {
    int code = 200,
    bool holding = false,
    List<Map<String, dynamic>> Function(String query)? byQuery,
    Duration answerAfter = Duration.zero,
  }) async {
    folder = Directory.systemTemp.createTempSync('konsou_quick_search_test');
    databases = await openDatabases(folder);
    requests = [];
    hold = _Hold();
    final client = MockClient((request) async {
      requests.add(request.url);
      await Future<void>.delayed(answerAfter);
      final offset = int.parse(request.url.queryParameters['offset'] ?? '0');
      final limit = int.parse(request.url.queryParameters['limit']!);
      final source = byQuery?.call(request.url.queryParameters['q']!) ?? all;
      return http.Response(
        jsonEncode({'data': source.skip(offset).take(limit).toList()}),
        code,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    });
    final services = buildServices(databases, folder, client: client);
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(services),
        if (holding)
          entrySearchProvider.overrideWith((ref) async {
            ref.watch(libraryRowsProvider);
            final search = _HeldSearch(databases, hold);
            await search.refresh();
            return search;
          }),
      ],
    );
  }

  // the pause before the online search, and the search itself
  Future<void> settle() => Future<void>.delayed(
    Timings.searchDebounce + const Duration(milliseconds: 400),
  );

  // Recent holds what was picked, so a test of it picks first
  Future<void> pick(List<String> ids) async {
    for (final id in ids) {
      await EntrySearch(databases).addPick((entryId: id, malId: null));
    }
  }

  tearDown(() async {
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  test('opens on the titles picked, the newest five', () async {
    await start([]);
    for (var i = 0; i < 7; i++) {
      await addEntry(databases, 'e$i', name: 'Title $i');
    }
    await pick([for (var i = 0; i < 7; i++) 'e$i']);
    await search().open();
    expect(state().open, isTrue);
    expect(state().recent, hasLength(5));
    expect(state().rows, hasLength(5));
  });

  test('a warmed search opens with its recent rows already in', () async {
    await start([]);
    for (var i = 0; i < 3; i++) {
      await addEntry(databases, 'e$i', name: 'Title $i');
    }
    await pick(['e0', 'e1', 'e2']);
    await search().warm();
    final opening = search().open();
    // no await: the rows are there on the first frame of the panel
    expect(state().open, isTrue);
    expect(state().recent, hasLength(3));
    await opening;
  });

  test('a pick made while it was closed shows once it has settled', () async {
    await start([]);
    await addEntry(databases, 'a', name: 'Title a');
    await pick(['a']);
    await search().open();
    search().close();
    await addEntry(databases, 'b', name: 'Title b');
    await pick(['b']);
    final opening = search().open();
    expect(state().recent, hasLength(1));
    await opening;
    expect(state().recent, hasLength(2));
  });

  test('closing while it settles reads nothing and stays closed', () async {
    await start([]);
    await addEntry(databases, 'a', name: 'Title a');
    await search().open();
    search().close();
    final opening = search().open();
    search().close();
    await opening;
    expect(state().open, isFalse);
    expect(state().recent, isEmpty);
  });

  test('words handed over are asked for as it opens', () async {
    await start([]);
    await addEntry(databases, 'a', name: 'Bleach');
    await search().openWith('bleach');
    await settle();
    expect(state().open, isTrue);
    expect(state().query, 'bleach');
    expect(state().mine, hasLength(1));
  });

  test('words typed while it settles still get their rows', () async {
    await start([]);
    await addEntry(databases, 'a', name: 'Bleach');
    await search().open();
    search().close();
    final opening = search().open();
    search().setQuery('bleach');
    await opening;
    await settle();
    expect(state().mine, hasLength(1));
    expect(state().query, 'bleach');
  });

  test('the list and online arrive together, rank together, and online never '
      'repeats the list', () async {
    await start([_page(1, 'Frieren'), _page(2, 'Frieren Recap')]);
    await addEntry(databases, 'a', malId: 1, name: 'Frieren');
    await search().open();
    search().setQuery('frieren');
    // the list waits for MAL, so nothing pops in after it
    expect(state().rows, isEmpty);
    expect(state().searching, isTrue);
    await settle();
    expect(state().searching, isFalse);
    expect(state().online.map((row) => row.name), ['Frieren Recap']);
    expect(state().rows.map((row) => row.name), ['Frieren', 'Frieren Recap']);
  });

  test(
    'a title added to the list while MAL answers never shows twice',
    () async {
      await start([
        _page(1, 'Frieren'),
        _page(2, 'Frieren Recap'),
      ], holding: true);
      await search().open();
      final reading = hold.next();
      search().setQuery('frieren');
      // the online filter has read the list, and has not written yet
      await reading;
      await addEntry(databases, 'a', malId: 1, name: 'Frieren');
      search()
        ..menuChanged(true, _closeMenu)
        ..menuChanged(false, _closeMenu);
      // the edit's own filter shows the answer, both groups at once
      while (state().searching) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      hold.let();
      await settle();
      expect(state().mine.map((row) => row.name), ['Frieren']);
      expect(state().online.map((row) => row.name), ['Frieren Recap']);
      expect(state().rows.map((row) => row.name), ['Frieren', 'Frieren Recap']);
      expect(state().searching, isFalse);
    },
  );

  test('an edit before the new answer leaves the search running', () async {
    await start([_page(1, 'One Piece')]);
    await search().open();
    search().setQuery('one');
    await settle();
    search()
      ..setQuery('one piece')
      ..menuChanged(true, _closeMenu)
      ..menuChanged(false, _closeMenu);
    // the edit is done well inside the pause before the new search
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(requests, hasLength(1));
    expect(state().searching, isTrue);
    await settle();
    expect(state().searching, isFalse);
  });

  // a held search for one, open, the word typed and its first answer in
  Future<void> startOnePiece() async {
    await start(
      const [],
      holding: true,
      byQuery: (query) => [
        if (query.contains('one')) _page(1, 'One Piece'),
        if (query.contains('piece')) _page(2, 'One Piece Film'),
      ],
    );
    await search().open();
    search().setQuery('one');
    await settle();
  }

  test('an edit that loses its turn leaves the search running', () async {
    await startOnePiece();
    var reading = hold.next();
    search()
      ..setQuery('one piece')
      ..menuChanged(true, _closeMenu)
      ..menuChanged(false, _closeMenu);
    // the edit reads the list first, then the new answer arrives and reads it
    await reading;
    expect(requests, hasLength(1));
    reading = hold.next();
    await reading;
    hold.let();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(state().searching, isTrue);
    hold.let();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(state().searching, isFalse);
    expect(state().online.map((row) => row.name), [
      'One Piece',
      'One Piece Film',
    ]);
  });

  test('an edit never drops the rows an answer wrote while it read', () async {
    await startOnePiece();
    expect(state().online.map((row) => row.name), ['One Piece']);
    final reading = hold.next();
    search()
      ..menuChanged(true, _closeMenu)
      ..menuChanged(false, _closeMenu);
    // the edit has read the list, with only the first answer to filter
    await reading;
    search().setQuery('one piece');
    await settle();
    expect(state().online.map((row) => row.name), [
      'One Piece',
      'One Piece Film',
    ]);
    hold.let();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(state().online.map((row) => row.name), [
      'One Piece',
      'One Piece Film',
    ]);
  });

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
    await addEntry(databases, 'a', name: 'Oshi no Ko');
    await search().open();
    search().setQuery('oshi no');
    await settle();
    expect(state().mine, hasLength(1));
    expect(state().online, hasLength(1));
  });

  test('a short search stays on the list and never asks online', () async {
    await start([_page(1, 'Ab')]);
    await addEntry(databases, 'a', name: 'Abc');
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
      await addEntry(databases, 'e$i', name: 'Frieren $i');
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

  // Frieren Recap found online, [first] done on its row as drawn until the
  // search reads the list again, and [then] on the same row once that add is
  // saved
  Future<void> actTwiceOnline(
    Future<void> Function(QuickRow row) first,
    Future<void> Function(QuickRow row) then,
  ) async {
    await start([_page(7, 'Frieren Recap')]);
    await search().open();
    search().setQuery('frieren');
    await settle();
    await container.read(shownEntryProvider.future);
    final online = state().online.single;
    final firstDone = first(online);
    await until(
      () => container.read(shownEntryProvider).value?.findTitle(7) != null,
    );
    await then(online);
    await firstDone;
  }

  test('a second tick on a title found online, once its add is saved, takes '
      'it back and never adds it again', () async {
    // the search opens in the step, so its notifier is read there
    Future<void> tick(QuickRow row) => search().toggleComplete(row);
    await actTwiceOnline(tick, tick);

    final record = databases.record;
    final entries = await record.select(record.entry).get();
    expect(entries.single.status, isNot(EntryStatus.completed.name));
  });

  test('a status picked on a title found online, once its add is saved, is '
      'set on its entry, not added again', () async {
    await actTwiceOnline(
      (row) => search().setStatus(row, EntryStatus.planned),
      (row) => search().setStatus(row, EntryStatus.watching),
    );

    expect(state().mine.single.status, EntryStatus.watching);
    // the row itself says so
    expect(container.read(toastHostProvider).shown, isNull);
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

  test('a new word keeps the rows on screen still until its answer', () async {
    await start([_page(1, 'One Piece'), _page(2, 'One Punch Man')]);
    await search().open();
    search().setQuery('one');
    await settle();
    final shown = state().rows.map((row) => row.name).toList();
    expect(shown, isNotEmpty);
    search().setQuery('one pu');
    expect(state().rows.map((row) => row.name), shown);
    expect(state().searching, isTrue);
    await settle();
    expect(state().searching, isFalse);
  });

  test('Enter waits for the new word\'s rows', () async {
    await start([_page(1, 'One Piece')]);
    final opened = <QuickRow>[];
    search().onOpenRow = opened.add;
    await search().open();
    search().setQuery('one');
    await settle();
    search().setQuery('one pi');
    search().activate();
    expect(opened, isEmpty);
    // the press counts: the first row opens as it comes
    await settle();
    expect(opened.single.name, 'One Piece');
    // the pick is still being written
    await settle();
  });

  test(
    'an early Enter is let go by more typing, an arrow or a close',
    () async {
      await start([_page(1, 'One Piece')]);
      final opened = <QuickRow>[];
      search().onOpenRow = opened.add;
      await search().open();
      search().setQuery('one');
      search().activate();
      search().setQuery('one pi');
      await settle();
      search().setQuery('one');
      search().activate();
      search().moveFocus(1);
      await settle();
      search().setQuery('one pi');
      search().activate();
      search().close();
      await settle();
      expect(opened, isEmpty);
    },
  );

  test('a slow MAL keeps the list rows waiting only so long', () async {
    await start([
      _page(2, 'Frieren Recap'),
    ], answerAfter: const Duration(seconds: 3));
    await addEntry(databases, 'a', malId: 1, name: 'Frieren');
    await search().open();
    search().setQuery('frieren');
    await Future<void>.delayed(
      Timings.searchDebounce +
          Timings.searchListWait +
          const Duration(milliseconds: 200),
    );
    expect(state().rows.map((row) => row.name), ['Frieren']);
    expect(state().searching, isTrue);
    while (state().searching) {
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    expect(state().rows.map((row) => row.name), ['Frieren', 'Frieren Recap']);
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
    await addEntry(databases, 'a', name: 'Bleach');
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
    await addEntry(databases, 'a', name: 'Bleach');
    await search().open();
    search().setQuery('bleach');
    await settle();
    await search().toggleComplete(state().mine.single);
    expect(state().mine.single.completed, isTrue);
    await search().toggleComplete(state().mine.single);
    expect(state().mine.single.completed, isFalse);
  });

  test('a tick goes by the status shown, not the one the rows were read '
      'with', () async {
    await start([]);
    await addEntry(databases, 'a', name: 'Bleach');
    await search().open();
    search().setQuery('bleach');
    await settle();
    await container.read(shownEntryProvider.future);
    // Completed is shown before the rows read it
    container
        .read(shownEntryProvider.notifier)
        .press('a', EntryStatus.completed, 0);
    await search().toggleComplete(state().mine.single);
    final saved = await (databases.record.select(
      databases.record.entry,
    )..where((row) => row.entryId.equals('a'))).getSingle();
    expect(saved.status, isNot(EntryStatus.completed.name));
  });

  test('an entry whose removal waits on its toast is not in the rows, from '
      'the first open on', () async {
    await start([]);
    await addEntry(databases, 'a', name: 'Bleach');
    await addEntry(databases, 'b', name: 'Naruto');
    await container.read(shownEntryProvider.future);
    container.read(libraryRemovingProvider.notifier).hide(['a']);
    await pick(['a', 'b']);
    await search().open();
    expect([for (final row in state().rows) row.entryId], ['b']);
    search().close();
    final opening = search().open();
    // no await: the rows on the panel's first frame
    expect([for (final row in state().rows) row.entryId], ['b']);
    await opening;
  });

  test(
    'an entry the shown entry map has not read yet stays in the rows',
    () async {
      await start([]);
      await addEntry(databases, 'a', name: 'Bleach');
      await container.read(shownEntryProvider.future);
      // written without telling the map, as a write it has not read yet
      await databases.record.customStatement(
        "INSERT INTO entry (entry_id, status, added_at, progress_changed_at, "
        "name) VALUES ('c', 'watching', 2, 2, 'Claymore')",
      );
      await pick(['a', 'c']);
      await search().open();
      expect([for (final row in state().rows) row.entryId], contains('c'));
    },
  );

  test('a title removed for good while the search is open shows among the '
      'titles found online', () async {
    await start([_page(269, 'Bleach')]);
    await addEntry(databases, 'a', malId: 269, name: 'Bleach');
    await container.read(shownEntryProvider.future);
    await search().open();
    search().setQuery('bleach');
    await settle();
    expect([for (final row in state().rows) row.key], ['a']);
    final actions = container.read(entryActionsProvider);
    await actions.removeWithUndo(['a']);
    await actions.finishRemovals();
    await settle();
    expect([for (final row in state().rows) row.key], ['m269']);
  });

  test('a removal that goes through while a new word waits on MAL leaves '
      'the old word\'s titles out', () async {
    await start(
      [],
      byQuery: (query) => query == 'bleach' ? [_page(269, 'Bleach')] : [],
      answerAfter: const Duration(seconds: 2),
    );
    await addEntry(databases, 'a', malId: 269, name: 'Bleach');
    await container.read(shownEntryProvider.future);
    await search().open();
    Future<void> answered() async {
      await Future<void>.delayed(Timings.searchDebounce);
      while (state().searching) {
        await Future<void>.delayed(const Duration(milliseconds: 20));
      }
    }

    search().setQuery('bleach');
    await answered();
    final actions = container.read(entryActionsProvider);
    await actions.removeWithUndo(['a']);
    // the list's rows for the new word show while MAL is still asked
    search().setQuery('naruto');
    await Future<void>.delayed(
      Timings.searchDebounce +
          Timings.searchListWait +
          const Duration(milliseconds: 200),
    );
    expect(state().searching, isTrue);
    await actions.finishRemovals();
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect([for (final row in state().rows) row.key], isNot(contains('m269')));
    await answered();
    expect(state().rows, isEmpty);
  });

  test('a phone asks MAL for the most it gives, and a filter narrows that '
      'without asking again', () async {
    TouchTarget.debugForce = true;
    addTearDown(() => TouchTarget.debugForce = null);
    await start([
      for (var i = 0; i < 40; i++) _page(100 + i, 'Frieren $i'),
      _page(1, 'Frieren the Movie', type: 'movie'),
    ]);
    await search().open();
    search().setQuery('frieren');
    await settle();
    expect(state().rows, hasLength(41));
    search().setFilter(QuickFilter.movie.press(state().filter));
    expect(state().searching, isFalse);
    expect(state().rows.single.name, 'Frieren the Movie');
    search().setFilter(QuickFilter.tv.press(state().filter));
    expect(state().rows, hasLength(40));
    await settle();
    expect(requests.single.queryParameters['limit'], '100');
  });

  test('My list never asks online, and leaving it does', () async {
    TouchTarget.debugForce = true;
    addTearDown(() => TouchTarget.debugForce = null);
    await start([_page(1, 'Frieren Recap')]);
    await addEntry(databases, 'a', name: 'Frieren');
    await addEntry(databases, 'b', name: 'Naruto');
    await search().open();
    search().setFilter(QuickFilter.mine.press(state().filter));
    // without words it is the whole list
    expect(state().rows, hasLength(2));
    search().setQuery('frieren');
    expect(state().rows.single.entryId, 'a');
    expect(state().searching, isFalse);
    await settle();
    expect(requests, isEmpty);
    search().setFilter(const LibraryFilter());
    await settle();
    expect(state().rows, hasLength(2));
    // nothing asked for: the recent titles again
    search().setQuery('');
    expect(state().asking, isFalse);
    expect(state().rows, isEmpty);
  });

  test('an episode added from a row is one more, and the title is in Recent '
      'next time', () async {
    await start(const []);
    await addEntry(databases, 'a', name: 'Frieren', status: 'watching');
    await search().open();
    search().setQuery('fr');
    await search().addEpisode(state().rows.single);
    final record = databases.record;
    final entry = await record.select(record.entry).getSingle();
    expect(entry.episodesWatched, 1);
    final picks = await EntrySearch(databases).findPicks();
    expect(picks.single.entryId, 'a');
  });

  test('closing clears the search', () async {
    await start([]);
    await search().open();
    search().setQuery('frieren');
    search().close();
    expect(state().open, isFalse);
    expect(state().query, isEmpty);
  });

  group('Discover', () {
    DiscoverSearch discover() =>
        container.read(discoverSearchProvider.notifier);
    QuickState found() => container.read(discoverSearchProvider);

    Future<void> opened() async {
      await discover().open();
      await settle();
    }

    test("starts with MAL's best, without what is on the list", () async {
      await start([_page(1, 'Frieren'), _page(2, 'Steins;Gate')]);
      await addEntry(databases, 'a', malId: 1, name: 'Frieren');
      await opened();
      expect(requests.single.path, endsWith('/anime/ranking'));
      expect([for (final row in found().rows) row.name], ['Steins;Gate']);
    });

    test('takes the words of Quick search along', () async {
      await start([_page(2, 'Steins;Gate')]);
      await opened();
      discover().take('gate');
      await settle();
      expect(found().query, 'gate');
      expect(requests.last.queryParameters['q'], 'gate');
    });

    test('keeps its rows as Quick search opens and closes', () async {
      await start([_page(2, 'Steins;Gate')]);
      await opened();
      final rows = found().rows;
      await search().open();
      search().close();
      expect(rows, isNotEmpty);
      expect(found().rows, rows);
    });

    test('a title added from it stays in its place', () async {
      await start([_page(2, 'Steins;Gate'), _page(3, 'Mushishi')]);
      await opened();
      await discover().setStatus(found().rows.first, EntryStatus.planned);
      await settle();
      expect(
        [for (final row in found().rows) (row.name, row.status)],
        [('Steins;Gate', EntryStatus.planned), ('Mushishi', null)],
      );
    });

    test('says so when MAL does not answer, and asks again later', () async {
      // a 500 would have the next one wait
      await start([], code: 400);
      await opened();
      expect(found().failed, isTrue);
      final asked = requests.length;
      await opened();
      expect(requests.length, greaterThan(asked));
    });
  });
}
