import 'dart:convert';

import '../data/generate_id.dart';
import '../data/record_database.dart';
import 'merge_records.dart';
import 'sync_record.dart';

// stays on this device: not in syncedSettings
const _broughtBackKey = 'sync.brought_back';

/// Remembers that the user brought the titles [entryIds] back from a file or
/// a copy, until a sync has looked at Drive. Another device may have removed
/// some of them, which this one can only learn then.
Future<void> saveBroughtBack(
  RecordDatabase record,
  Iterable<String> entryIds,
) async {
  final all = {...await readBroughtBack(record), ...entryIds};
  if (all.isEmpty) return;
  await record.writeSetting(_broughtBackKey, jsonEncode(all.toList()), 0);
}

/// The titles brought back since the last sync.
Future<Set<String>> readBroughtBack(RecordDatabase record) async {
  final saved = await record.readSetting(_broughtBackKey);
  return saved == null
      ? {}
      : (jsonDecode(saved) as List).cast<String>().toSet();
}

/// Forgets what [saveBroughtBack] kept.
Future<void> removeBroughtBack(RecordDatabase record) => (record.delete(
  record.setting,
)..where((setting) => setting.key.equals(_broughtBackKey))).go();

/// Merges this device's record with Drive's. A removal is final for its id,
/// so a title among [broughtBack] that Drive's removals would take away again
/// moves to a new id first, [newIds] by the old one. [local] is the record
/// with those ids.
({SyncRecord local, SyncRecord merged, Map<String, String> newIds})
mergeWithDrive(SyncRecord local, SyncRecord drive, Set<String> broughtBack) {
  final merged = mergeRecords(local, drive);
  final alive = {for (final entry in merged.entries) entry['entry_id']};
  final foldedInto = {
    for (final row in merged.aliases) row['alias_id']: row['entry_id'],
  };
  final newIds = {
    for (final entry in local.entries)
      if (entry['entry_id'] case final String id
          when broughtBack.contains(id) &&
              !alive.contains(foldedInto[id] ?? id))
        id: generateId(),
  };
  if (newIds.isEmpty) return (local: local, merged: merged, newIds: newIds);

  List<Row> rekey(List<Row> rows) => [
    for (final row in rows)
      {...row, 'entry_id': newIds[row['entry_id']] ?? row['entry_id']},
  ];
  final moved = SyncRecord(
    entries: rekey(local.entries),
    completions: rekey(local.completions),
    completionRemovals: rekey(local.completionRemovals),
    alerts: rekey(local.alerts),
    alertRemovals: rekey(local.alertRemovals),
    deletions: local.deletions,
    declines: rekey(local.declines),
    aliases: local.aliases,
    settings: local.settings,
  );
  return (local: moved, merged: mergeRecords(moved, drive), newIds: newIds);
}
