import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/backup/add_list.dart';
import 'package:konsou/backup/export_mal_list.dart';
import 'package:konsou/backup/list_file.dart';
import 'package:konsou/backup/list_file_refused.dart';
import 'package:konsou/backup/mal_list.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/import/import_old_list.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/sync/local_record.dart';
import 'package:konsou/sync/sync_record.dart';

import '../support/sync_rows.dart';
import '../support/temp_databases.dart';
import '../support/test_list.dart';

Uint8List encode(String text) => Uint8List.fromList(utf8.encode(text));

void main() {
  late Databases databases;
  final now = DateTime(2026, 12, 22, 15);

  setUp(() async {
    databases = await openTempDatabases();
  });

  Future<List<Map<String, Object?>>> select(String sql) async => [
    for (final row in await databases.record.customSelect(sql).get()) row.data,
  ];

  Future<AddCounts> add(String text) async =>
      addList(databases, await readListFile(encode(text), now));

  final malFile = writeMalList([
    MalTitle(
      malId: 1,
      name: 'Alpha',
      status: EntryStatus.completed,
      totalEpisodes: 12,
      episodesWatched: 12,
      score: 9,
      finishedAt: DateTime(2023, 5, 11, 12),
      rewatches: 1,
      notes: 'good',
    ),
    const MalTitle(malId: 2, name: 'Bravo', status: EntryStatus.completed),
    const MalTitle(malId: 3, name: 'Charlie', status: EntryStatus.planned),
  ]);

  test('a MyAnimeList file adds its titles, watches and names', () async {
    expect(await add(malFile), (added: 3, kept: 0, unread: 0));
    expect(
      await select(
        'SELECT name, status, score, notes FROM entry ORDER BY name',
      ),
      [
        {'name': 'Alpha', 'status': 'completed', 'score': 9, 'notes': 'good'},
        {'name': 'Bravo', 'status': 'completed', 'score': null, 'notes': null},
        {
          'name': 'Charlie',
          'status': 'plan_to_watch',
          'score': null,
          'notes': null,
        },
      ],
    );
    final finished = DateTime(2023, 5, 11, 12).millisecondsSinceEpoch;
    expect(
      await select(
        'SELECT name, watch_number, completed_at, is_estimated '
        'FROM completion ORDER BY name, watch_number',
      ),
      [
        {
          'name': 'Alpha',
          'watch_number': 0,
          'completed_at': finished,
          'is_estimated': 0,
        },
        {
          'name': 'Alpha',
          'watch_number': 1,
          'completed_at': finished,
          'is_estimated': 1,
        },
        {
          'name': 'Bravo',
          'watch_number': 0,
          'completed_at': now.millisecondsSinceEpoch,
          'is_estimated': 1,
        },
      ],
    );
  });

  test('a zipped file reads the same', () async {
    final file = await readListFile(
      Uint8List.fromList(gzip.encode(utf8.encode(malFile))),
      now,
    );
    expect(file.record.entries, hasLength(3));
  });

  test('a title already in the library stays as it is', () async {
    await add(
      writeMalList(const [
        MalTitle(
          malId: 1,
          name: 'Alpha',
          status: EntryStatus.watching,
          episodesWatched: 5,
        ),
      ]),
    );
    final file = await readListFile(encode(malFile), now);
    const counts = (added: 2, kept: 1, unread: 0);
    expect(await countList(databases, file), counts);
    expect(await select('SELECT 1 FROM entry'), hasLength(1));
    expect(await addList(databases, file), counts);
    expect(
      await select(
        "SELECT status, episodes_watched, score FROM entry WHERE name = 'Alpha'",
      ),
      [
        {'status': 'watching', 'episodes_watched': 5, 'score': null},
      ],
    );
    expect(await add(malFile), (added: 0, kept: 3, unread: 0));
  });

  test('a backup brings back a title that was removed since', () async {
    await add(malFile);
    final backup = (await readLocalRecord(databases.record)).toJson();
    final id =
        (await select("SELECT entry_id FROM entry WHERE name = 'Alpha'"))
                .single['entry_id']!
            as String;
    await EntryEdits(databases: databases).remove([id]);

    expect(await add(backup), (added: 1, kept: 2, unread: 0));
    final back = await select(
      'SELECT entry.entry_id, count(*) AS watches FROM entry '
      'JOIN completion USING (entry_id) WHERE score = 9',
    );
    expect(back.single['entry_id'], isNot(id));
    expect(back.single['watches'], 2);
  });

  test('a file from a newer Konsou or a broken one is refused', () async {
    Matcher refusedAs(RefusedFile reason) => throwsA(
      isA<ListFileRefused>().having((error) => error.reason, 'reason', reason),
    );
    Future<ListFile> read(String text) => readListFile(encode(text), now);
    await expectLater(
      read('{"format": ${recordFormat + 1}, "entries": []}'),
      refusedAs(RefusedFile.newerKonsou),
    );
    final backup = SyncRecord(entries: [buildEntry('a')]).toJson();
    await expectLater(
      read(backup.substring(0, backup.length - 5)),
      refusedAs(RefusedFile.cutOff),
    );
    for (final text in ['', 'hello', '{"a": 1}', '{"a"', '[1, 2']) {
      await expectLater(read(text), refusedAs(RefusedFile.notAList));
    }
  });

  test("the old app's export list comes in with its names", () async {
    expect(
      await add(
        '[{"anilist_id": 5, "mal_id": 9, "title_romaji": "Old one", '
        '"status": "watching", "added_at": 1700000000000, '
        '"updated_at": 1700000000000}, "not a row"]',
      ),
      (added: 1, kept: 0, unread: 1),
    );
    expect(await select('SELECT name, status FROM entry'), [
      {'name': 'Old one', 'status': 'watching'},
    ]);
  });

  test(
    'titles MyAnimeList has no page for are named with the reason',
    () async {
      await writeLocalRecord(
        databases.record,
        SyncRecord(
          entries: [
            buildEntry('a', name: 'Home video'),
            buildEntry('b', malId: 7, progressAt: 2),
            buildEntry('c', malId: 7, progressAt: 9, episodes: 4),
          ],
        ),
        names: {'b': 'Part one', 'c': 'Part two'},
      );
      final export = await exportMalList(databases);
      expect(export.written, 1);
      expect(export.leftOut, [
        (name: 'Home video', reason: LeftOutReason.notLinked),
        (name: 'Part one', reason: LeftOutReason.samePage),
      ]);
      expect(readMalList(export.text).titles.single.episodesWatched, 4);
    },
  );

  group('the test list', () {
    test('a full backup comes back with nothing lost', () async {
      await importOldDatabase(File(testListPath), databases);
      final before = (await readLocalRecord(databases.record)).toJson();
      final empty = await openTempDatabases();
      final counts = await addList(
        empty,
        await readListFile(encode(before), now),
      );
      expect(counts.added, 6499);
      final after = await readLocalRecord(empty.record);
      final wanted = SyncRecord.fromJson(before);
      expect(after.entries, wanted.entries);
      expect(after.completions, wanted.completions);
      expect(after.settings, wanted.settings);
      final ids = {for (final entry in wanted.entries) entry['entry_id']};
      expect(
        after.alerts,
        wanted.alerts.where((row) => ids.contains(row['entry_id'])),
      );
    });

    test('a MyAnimeList file holds or names every title', () async {
      await importOldDatabase(File(testListPath), databases);
      final export = await exportMalList(databases);
      expect(export.written + export.leftOut.length, 6499);
      final list = readMalList(export.text);
      expect(list.unread, 0);
      expect(list.titles, hasLength(export.written));

      final empty = await openTempDatabases();
      await addList(empty, await readListFile(encode(export.text), now));
      final again = await exportMalList(empty);
      Map<int, String> rows(String text) => {
        for (final title in readMalList(text).titles)
          title.malId:
              '${title.status} ${title.episodesWatched} ${title.score} '
              '${title.startedAt} ${title.finishedAt} ${title.notes}',
      };
      expect(rows(again.text), rows(export.text));
    });
  }, skip: skipWithoutTestList);
}
