import 'dart:io';
import 'dart:math';

import '../data/databases.dart';
import '../data/edit_clock.dart';
import '../data/generate_id.dart';
import '../import/import_old_list.dart' show legacyIdPrefix;
import '../sync/brought_back.dart';
import '../sync/local_record.dart';
import '../sync/merge_records.dart';
import '../sync/sync_record.dart';

/// Makes the record what it was in [copy], a daily copy, and gives every
/// change the time of now, so the other devices take it over at their next
/// sync instead of bringing the present state back.
Future<void> restoreCopy(Databases databases, File copy, DateTime now) async {
  final (old, names) = await _readCopy(copy);
  final record = databases.record;
  await record.transaction(() async {
    final present = await readLocalRecord(record);
    // edits made here are not in the newest time seen, so a clock set back
    // since the last one would lose to it
    final time = pickEditTime(
      await readEditTime(record, now),
      max(present.newestTime, old.newestTime),
    );
    final (restored, newIds) = buildRestored(present, old, time);
    await writeLocalRecord(
      record,
      mergeRecords(present, restored),
      names: {
        for (final MapEntry(key: id, value: name) in names.entries)
          newIds[id] ?? id: name,
      },
    );
    await saveSeenTime(record, restored.newestTime);
    await saveBroughtBack(record, [
      for (final entry in restored.entries) entry['entry_id']! as String,
    ]);
  });
}

/// Opened in a folder of its own, so an older copy is brought up to date
/// there and the copy itself is never written to.
Future<(SyncRecord, Map<String, String>)> _readCopy(File copy) async {
  final folder = await Directory.systemTemp.createTemp('konsou_restore');
  try {
    await copy.copy(
      '${folder.path}${Platform.pathSeparator}$recordDatabaseName',
    );
    final scratch = await openDatabases(folder);
    try {
      return (
        await readLocalRecord(scratch.record),
        await readEntryNames(scratch.record),
      );
    } finally {
      await scratch.close();
    }
  } finally {
    await folder.delete(recursive: true);
  }
}

/// A record that turns [present] into [old] when the two are merged, on this
/// device and on any other holding [present]. [time] is later than every
/// change in either. Also gives the new id of each title that needed one.
(SyncRecord, Map<String, String>) buildRestored(
  SyncRecord present,
  SyncRecord old,
  int time,
) {
  // a merge never brings a removed or folded id back, except an id the old
  // app's list made, where the later side wins
  final spent = {
    for (final row in present.deletions)
      if (!(row['entry_id'] as String).startsWith(legacyIdPrefix))
        row['entry_id'],
    for (final row in present.aliases) row['alias_id'],
  };
  final newIds = {
    for (final entry in old.entries)
      if (spent.contains(entry['entry_id']))
        entry['entry_id'] as String: generateId(),
  };
  Row rekey(Row row) => {
    ...row,
    'entry_id': newIds[row['entry_id']] ?? row['entry_id'],
  };

  final entries = [
    for (final entry in old.entries)
      {...rekey(entry), for (final column in entryGroups.keys) column: time},
  ];
  final alive = {for (final entry in entries) entry['entry_id']};

  final completions = _restoreRows(
    present: present.completions,
    removals: present.completionRemovals,
    old: old.completions.map(rekey),
    key: const ['entry_id', 'watch_number', 'completed_at'],
    timeColumn: 'completed_at',
  );
  final alerts = _restoreRows(
    present: present.alerts,
    removals: present.alertRemovals,
    old: old.alerts.map(rekey),
    key: const [
      'entry_id',
      'related_provider',
      'related_provider_id',
      'type',
      'created_at',
    ],
    timeColumn: 'created_at',
  );
  return (
    SyncRecord(
      entries: entries,
      completions: completions.rows,
      completionRemovals: [
        for (final row in completions.dropped)
          orderColumns({...row, 'removed_at': time}, completionRemovalColumns),
      ],
      alerts: alerts.rows,
      alertRemovals: [
        for (final row in alerts.dropped)
          orderColumns({...row, 'removed_at': time}, alertRemovalColumns),
      ],
      deletions: [
        for (final entry in present.entries)
          if (!alive.contains(entry['entry_id']))
            {'entry_id': entry['entry_id'], 'deleted_at': time},
      ],
      declines: old.declines.map(rekey).toList(),
      settings: [
        for (final row in old.settings) {...row, 'updated_at': time},
      ],
    ),
    newIds,
  );
}

/// The [old] rows as they must be to win a merge, and the [present] rows that
/// have to be taken back. A row taken back once stays so under its [key], so
/// one that returns is moved a millisecond, which makes it a different row.
({List<Row> rows, List<Row> dropped}) _restoreRows({
  required List<Row> present,
  required List<Row> removals,
  required Iterable<Row> old,
  required List<String> key,
  required String timeColumn,
}) {
  String keyOf(Row row) => key.map((column) => row[column]).join(' ');
  final presentByKey = {for (final row in present) keyOf(row): row};
  final taken = {for (final row in removals) keyOf(row)};
  final rows = <Row>[];
  final keptKeys = <String>{};
  for (final row in old) {
    final here = presentByKey[keyOf(row)];
    if (here != null && _isSame(here, row)) {
      keptKeys.add(keyOf(row));
      rows.add(row);
      continue;
    }
    var moved = row;
    while (taken.contains(keyOf(moved)) ||
        presentByKey.containsKey(keyOf(moved))) {
      moved = {...moved, timeColumn: (moved[timeColumn] as int) + 1};
    }
    rows.add(moved);
  }
  return (
    rows: rows,
    dropped: [
      for (final MapEntry(key: rowKey, value: row) in presentByKey.entries)
        if (!keptKeys.contains(rowKey)) row,
    ],
  );
}

bool _isSame(Row a, Row b) => a.keys.every((column) => a[column] == b[column]);
