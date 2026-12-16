import 'package:drift/drift.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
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

  test('recent entries are the last changed, newest first', () async {
    for (var number = 1; number <= 7; number++) {
      await addEntry(databases, 'e$number', changedAt: number * 10);
    }
    final search = await loadedSearch();
    expect(await search.findRecent(), ['e7', 'e6', 'e5', 'e4', 'e3']);
    expect(await search.findRecent(count: 2), ['e7', 'e6']);
  });

  test(
    'a score change moves an entry to the front of the recent ones',
    () async {
      await addEntry(databases, 'old', changedAt: 10);
      await addEntry(databases, 'new', changedAt: 20);
      final record = databases.record;
      await (record.update(record.entry)
            ..where((row) => row.entryId.equals('old')))
          .write(const EntryCompanion(scoreChangedAt: Value(30)));
      final search = await loadedSearch();
      expect(await search.findRecent(), ['old', 'new']);
    },
  );

  test('MAL pages already linked to an entry are dropped', () async {
    await addEntry(databases, 'frieren', malId: 52991);
    final search = await loadedSearch();
    expect(await search.dropListed([52991, 56885, 1]), [56885, 1]);
    expect(await search.dropListed([]), isEmpty);
  });
}
