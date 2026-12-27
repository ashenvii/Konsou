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

/// The old app's list with the titles that the removals in [known] would keep
/// out changed at [time], so they come in again, and how many those are. Their
/// ids are the same on every device, so a later change takes a removal back.
({SyncRecord oldList, int titles}) restoreOldTitles(
  SyncRecord oldList,
  SyncRecord known,
  int time,
) {
  final merged = mergeRecords(known, oldList);
  final alive = {for (final entry in merged.entries) entry['entry_id']};
  final foldedInto = {
    for (final row in merged.aliases) row['alias_id']: row['entry_id'],
  };
  final removed = {
    for (final entry in oldList.entries)
      if (entry['entry_id'] case final id
          when !alive.contains(foldedInto[id] ?? id))
        id,
  };
  return (
    oldList: SyncRecord(
      entries: [
        for (final entry in oldList.entries)
          removed.contains(entry['entry_id'])
              ? {...entry, 'link_changed_at': time}
              : entry,
      ],
      completions: oldList.completions,
      completionRemovals: oldList.completionRemovals,
      alerts: oldList.alerts,
      alertRemovals: oldList.alertRemovals,
      deletions: oldList.deletions,
      declines: oldList.declines,
      aliases: oldList.aliases,
      settings: oldList.settings,
    ),
    titles: removed.length,
  );
}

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
