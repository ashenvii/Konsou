import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/search/entry_search.dart';

import '../support/temp_databases.dart';
import '../support/detail_rows.dart';

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  Future<EntrySearch> loadedSearch() async {
    final search = EntrySearch(databases);
    await search.refresh();
    return search;
  }

  test(
    'finds a linked entry by its MAL titles and a not-linked one by name',
    () async {
      await addEntry(databases, 'frieren', malId: 52991);
      await addDetail(
        databases,
        52991,
        '{"title": "Sousou no Frieren", "alternative_titles": '
        '{"en": "Frieren: Beyond Journey\'s End"}}',
      );
      await addEntry(databases, 'rick', name: 'Rick and Morty');
      final search = await loadedSearch();
      expect(search.findEntries('beyond journey'), ['frieren']);
      expect(search.findEntries('rick morty'), ['rick']);
      expect(search.matchingEntries('beyond journey'), {'frieren'});
      expect(search.matchingEntries('rick morty'), {'rick'});
      expect(search.matchingEntries('nothing like it'), isEmpty);
    },
  );

  test('a misspelled word still finds the entry', () async {
    await addEntry(databases, 'frieren', malId: 52991);
    await addDetail(databases, 52991, '{"title": "Sousou no Frieren"}');
    final search = await loadedSearch();
    expect(search.findEntries('frieran'), ['frieren']);
  });

  test('titles not on the list never come back', () async {
    await addEntry(databases, 'frieren', malId: 52991);
    await addDetail(databases, 52991, '{"title": "Sousou no Frieren"}');
    await addDetail(
      databases,
      56885,
      '{"title": "Sousou no Frieren 2nd Season"}',
    );
    final search = await loadedSearch();
    expect(search.findEntries('frieren'), ['frieren']);
  });

  test('nothing is found before the first refresh', () async {
    await addEntry(databases, 'rick', name: 'Rick and Morty');
    expect(EntrySearch(databases).findEntries('rick'), isEmpty);
  });

  test('refresh picks up an entry added after the last one', () async {
    final search = await loadedSearch();
    await addEntry(databases, 'rick', name: 'Rick and Morty');
    expect(search.findEntries('rick'), isEmpty);
    await search.refresh();
    expect(search.findEntries('rick'), ['rick']);
  });

  test('picks come back newest first, each title once', () async {
    final search = await loadedSearch();
    expect(await search.findPicks(), isEmpty);
    await search.addPick((entryId: 'a', malId: 1));
    await search.addPick((entryId: null, malId: 2));
    // the first one again, known only by its MAL page
    await search.addPick((entryId: null, malId: 1));
    expect(await search.findPicks(), [
      (entryId: null, malId: 1),
      (entryId: null, malId: 2),
    ]);
  });

  test('only the newest picks are kept, and Clear forgets them', () async {
    final search = await loadedSearch();
    for (var mal = 1; mal <= picksKept + 2; mal++) {
      await search.addPick((entryId: null, malId: mal));
    }
    expect(
      [for (final pick in await search.findPicks()) pick.malId],
      [7, 6, 5, 4, 3],
    );
    await search.removePicks();
    expect(await search.findPicks(), isEmpty);
  });

  test('MAL pages already linked to an entry are dropped', () async {
    await addEntry(databases, 'frieren', malId: 52991);
    final search = await loadedSearch();
    expect(await search.dropListed([52991, 56885, 1]), [56885, 1]);
    expect(await search.dropListed([]), isEmpty);
  });
}
