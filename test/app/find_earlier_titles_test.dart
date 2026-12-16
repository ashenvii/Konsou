import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/app/find_earlier_titles.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/title_language.dart';

import '../support/temp_databases.dart';
import '../support/detail_rows.dart';

void main() {
  late Databases databases;

  setUp(() async {
    databases = await openTempDatabases();
  });

  // S1 (1), S2 (2), S3 (3) in a chain, a movie (10) that is a side story of S1
  Future<void> addChain({
    String s1Status = 'plan_to_watch',
    bool s1OnList = true,
    bool s2OnList = false,
  }) async {
    await addTitle(
      databases,
      1,
      '2019-01-01',
      relations: [relate(2, 'sequel'), relate(10, 'side_story')],
      entryId: s1OnList ? 'e1' : null,
      status: s1Status,
    );
    await addTitle(
      databases,
      2,
      '2020-01-01',
      relations: [relate(1, 'prequel'), relate(3, 'sequel')],
      entryId: s2OnList ? 'e2' : null,
      status: 'plan_to_watch',
    );
    await addTitle(
      databases,
      3,
      '2021-01-01',
      relations: [relate(2, 'prequel')],
      entryId: 'e3',
      status: 'completed',
    );
    await addTitle(
      databases,
      10,
      '2020-06-01',
      type: 'movie',
      relations: [relate(1, 'parent_story')],
    );
  }

  Future<List<EarlierTitle>> find(String entryId) =>
      findEarlierTitles(databases, entryId, TitleLanguage.romaji);

  test('lists the earlier stories by date, then the earlier extras', () async {
    await addChain();
    final found = await find('e3');
    expect(found.map((title) => title.malId), [1, 2, 10]);
    expect(found.map((title) => title.isExtra), [false, false, true]);
  });

  test('says which are on the list and which are not', () async {
    await addChain();
    final found = await find('e3');
    expect(found.map((title) => title.entryId), ['e1', null, null]);
    expect(found.first.name, 'Title 1');
  });

  test('leaves out titles that are already completed', () async {
    await addChain(s1Status: 'completed');
    expect((await find('e3')).map((title) => title.malId), [2, 10]);
  });

  test('leaves out titles marked rewatching or not interested', () async {
    await addChain(s1Status: 'rewatching', s2OnList: true);
    final record = databases.record;
    await (record.update(record.entry)..where((e) => e.entryId.equals('e2')))
        .write(const EntryCompanion(status: Value('not_interested')));
    expect((await find('e3')).map((title) => title.malId), [10]);
  });

  test('only titles released before the finished one count', () async {
    await addChain();
    expect(await find('e1'), isEmpty);
  });

  test('a title that has not aired is never offered', () async {
    await addChain();
    final details = databases.details;
    await details.customStatement(
      "UPDATE detail SET json = json_set(json, '\$.status', 'not_yet_aired') "
      'WHERE provider_id = 2',
    );
    expect((await find('e3')).map((title) => title.malId), [1, 10]);
  });

  test('a title with no franchise or no details has nothing earlier', () async {
    await addTitle(
      databases,
      5,
      '2020-01-01',
      entryId: 'solo',
      status: 'completed',
    );
    expect(await find('solo'), isEmpty);
    await addEntry(databases, 'bare', status: 'completed', changedAt: 5);
    expect(await find('bare'), isEmpty);
  });
}
