import 'package:drift/drift.dart';

import '../data/edit_clock.dart';
import '../data/record_database.dart';
import '../sync/local_record.dart';
import '../sync/merge_records.dart';
import '../sync/sync_record.dart';

/// Removes every title and tells sync about each one, so Drive and the other
/// devices lose them at their next sync.
Future<void> removeEverywhere(RecordDatabase record, DateTime now) =>
    record.transaction(() async {
      final present = await readLocalRecord(record);
      final time = pickEditTime(
        await readEditTime(record, now),
        present.newestTime,
      );
      final removals = SyncRecord(
        deletions: [
          for (final entry in present.entries)
            {'entry_id': entry['entry_id'], 'deleted_at': time},
        ],
      );
      await writeLocalRecord(record, mergeRecords(present, removals));
      await saveSeenTime(record, time);
    });

/// Removes every title from this device and leaves no word of it for sync.
/// Must run signed out: the next sync brings back what Drive holds.
Future<void> removeHere(RecordDatabase record) => record.transaction(() async {
  // the marks of removed titles go too: kept, they would take titles out of
  // another account signed in here later
  await writeLocalRecord(record, SyncRecord());
  // else the next sign-in takes Drive's file as already read, and writes the
  // empty library over it
  await record
      .update(record.device)
      .write(
        const DeviceCompanion(
          driveVersion: Value(null),
          driveHash: Value(null),
        ),
      );
});
