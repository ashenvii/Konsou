import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/backup/restore_copy.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/local_copies.dart';
import 'package:konsou/import/import_old_list.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/sync/local_record.dart';
import 'package:konsou/sync/merge_records.dart';
import 'package:konsou/sync/sync_record.dart';

import '../support/sync_rows.dart';
import '../support/test_list.dart';

/// What a user would see of a record: everything but ids and change times.
List<String> describe(SyncRecord record) {
  List<String> rowsOf(List<Row> rows, Object? id, List<String> columns) => [
    for (final row in rows)
      if (row['entry_id'] == id)
        [for (final column in columns) row[column]].join(' '),
  ];
  return [
    for (final entry in record.entries)
      [
        entry['name'],
        entry['references'],
        entry['status'],
        entry['episodes_watched'],
        entry['score'],
        entry['notes'],
        entry['started_at'],
        // a watch that returns may move a few milliseconds
        rowsOf(
          [
            for (final row in record.completions)
              {...row, 'completed_at': (row['completed_at']! as int) ~/ 1000},
          ],
          entry['entry_id'],
          ['watch_number', 'completed_at', 'episodes_watched', 'is_estimated'],
        ),
        rowsOf(record.alerts, entry['entry_id'], [
          'related_provider_id',
          'type',
          'seen',
          'dismissed',
        ]),
      ].join('|'),
  ]..sort();
}

void main() {
  late Directory folder;
  late Databases databases;
  final now = DateTime(2026, 12, 22, 15);

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_restore_test');
    databases = await openDatabases(folder);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  final old = SyncRecord(
    entries: [
      buildEntry('kept', malId: 1, status: 'completed', score: 8, notes: 'a'),
      buildEntry('removed', malId: 2, status: 'completed', episodes: 3),
      buildEntry('${legacyIdPrefix}9', malId: 9, episodes: 2),
      buildEntry('loose', name: 'No page'),
    ],
    completions: [
      buildCompletion('kept', 0, 1000000),
      buildCompletion('kept', 1, 2000000),
      buildCompletion('removed', 0, 3000000),
    ],
    alerts: [buildAlert('kept', 50)],
    settings: [
      {'key': 'title_language', 'value': 'english', 'updated_at': 5},
    ],
  );

  /// The same list after a while: titles removed, added, folded and changed.
  final present = SyncRecord(
    entries: [
      buildEntry(
        'kept',
        malId: 1,
        progressAt: 900,
        scoreAt: 900,
        notesAt: 900,
        episodes: 7,
        score: 2,
      ),
      buildEntry('new', malId: 3, progressAt: 950),
    ],
    completions: [
      buildCompletion('kept', 0, 1000000, estimated: true),
      buildCompletion('new', 0, 4000000),
    ],
    completionRemovals: [buildCompletionRemoval('kept', 1, 2000000)],
    alerts: [buildAlert('kept', 50, seen: 1), buildAlert('new', 51)],
    deletions: [
      {'entry_id': 'removed', 'deleted_at': 920},
      {'entry_id': '${legacyIdPrefix}9', 'deleted_at': 930},
    ],
    aliases: [
      {'alias_id': 'loose', 'entry_id': 'new'},
    ],
    settings: [
      {'key': 'title_language', 'value': 'romaji', 'updated_at': 800},
    ],
  );

  test('a restored record wins over the present one, both ways round', () {
    final (restored, _) = buildRestored(present, old, 10000);
    for (final merged in [
      mergeRecords(present, restored),
      mergeRecords(restored, present),
    ]) {
      expect(describe(merged), describe(old));
      expect(merged.settings.single['value'], 'english');
      // the other device sends its state again; nothing comes back
      expect(mergeRecords(merged, present).toJson(), merged.toJson());
    }
  });

  test('restoring twice, then the way back, each give the copy asked for', () {
    final first = mergeRecords(present, buildRestored(present, old, 10000).$1);
    final back = mergeRecords(first, buildRestored(first, present, 20000).$1);
    expect(describe(back), describe(present));
    final again = mergeRecords(back, buildRestored(back, old, 30000).$1);
    expect(describe(again), describe(old));
    expect(describe(mergeRecords(again, first)), describe(old));
  });

  test('a copy on disk comes back with the names it had', () async {
    await writeLocalRecord(
      databases.record,
      old,
      names: {
        'kept': 'Alpha',
        'removed': 'Bravo',
        '${legacyIdPrefix}9': 'Nine',
      },
    );
    final before = await readLocalRecord(databases.record);
    await saveDailyCopy(folder, now);
    final edits = EntryEdits(databases: databases, now: () => now);
    await edits.remove(['removed', 'loose']);
    await edits.setScore('kept', 1);
    await edits.setStatus('${legacyIdPrefix}9', EntryStatus.dropped);

    final copy = (await listLocalCopies(folder)).single;
    // a clock behind the last edit must not make the copy lose
    await restoreCopy(databases, copy.file, DateTime(2020));

    final after = await readLocalRecord(databases.record);
    expect(describe(after), describe(before));
    final names = await readEntryNames(databases.record);
    expect(
      names.values,
      unorderedEquals(['Alpha', 'Bravo', 'Nine', 'No page']),
    );
    await edits.setScore('kept', 3);
    final merged = mergeRecords(await readLocalRecord(databases.record), after);
    expect(
      merged.entries.firstWhere((row) => row['entry_id'] == 'kept')['score'],
      3,
    );
  });

  test('the test list goes back after everything on it is removed', () async {
    await importOldDatabase(File(testListPath), databases);
    final before = await readLocalRecord(databases.record);
    await saveDailyCopy(folder, now);
    await writeLocalRecord(
      databases.record,
      SyncRecord(
        deletions: [
          for (final entry in before.entries)
            {'entry_id': entry['entry_id'], 'deleted_at': 5},
        ],
      ),
    );
    await restoreCopy(
      databases,
      (await listLocalCopies(folder)).single.file,
      now,
    );
    final after = await readLocalRecord(databases.record);
    expect(describe(after), describe(before));
  }, skip: skipWithoutTestList);
}
