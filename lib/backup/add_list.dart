import '../data/databases.dart';
import '../data/edit_clock.dart';
import '../data/generate_id.dart';
import '../sync/brought_back.dart';
import '../sync/local_record.dart';
import '../sync/merge_records.dart';
import '../sync/sync_record.dart';
import 'list_file.dart';

/// What adding a list would do: how many titles are new, how many are in the
/// library already and stay as they are, and how many could not be read.
typedef AddCounts = ({int added, int kept, int unread});

/// Counts what [addList] would do, without writing anything.
Future<AddCounts> countList(Databases databases, ListFile file) async {
  final present = await readLocalRecord(databases.record);
  return _count(file, _findNew(present, file.record));
}

/// Adds the titles of [file] that are not in the library, with their finished
/// watches. A title already there is not touched. [asked] is whether the user
/// chose the file, so its titles stay even where another device removed them.
Future<AddCounts> addList(
  Databases databases,
  ListFile file, {
  bool asked = true,
}) {
  final record = databases.record;
  return record.transaction(() async {
    final present = await readLocalRecord(record);
    final found = _findNew(present, file.record);
    final ids = {for (final entry in found) entry['entry_id'] as String};

    // a removed or folded id stays that way on every device, so a title that
    // comes back under one gets a new id
    final spent = {
      for (final row in present.deletions) row['entry_id'],
      for (final row in present.aliases) row['alias_id'],
    };
    final newIds = {
      for (final id in ids) id: spent.contains(id) ? generateId() : id,
    };
    List<Row> take(List<Row> rows) => [
      for (final row in rows)
        if (newIds[row['entry_id']] case final id?) {...row, 'entry_id': id},
    ];
    final settingsHere = {for (final row in present.settings) row['key']};
    final merged = mergeRecords(
      present,
      SyncRecord(
        entries: take(found),
        completions: take(file.record.completions),
        alerts: take(file.record.alerts),
        declines: take(file.record.declines),
        settings: [
          for (final row in file.record.settings)
            if (!settingsHere.contains(row['key'])) row,
        ],
      ),
    );
    final names = {
      for (final MapEntry(key: id, value: newId) in newIds.entries)
        newId: ?file.names[id],
    };
    await writeLocalRecord(record, merged, names: names);
    await saveSeenTime(record, merged.newestTime);
    if (asked) await saveBroughtBack(record, newIds.values);
    return _count(file, found);
  });
}

AddCounts _count(ListFile file, List<Row> found) => (
  added: found.length,
  kept: file.record.entries.length - found.length,
  unread: file.unread,
);

/// The entries of [incoming] whose id and pages are both unknown here.
List<Row> _findNew(SyncRecord present, SyncRecord incoming) {
  final ids = {for (final entry in present.entries) entry['entry_id']};
  final pages = {for (final entry in present.entries) ..._readPages(entry)};
  return [
    for (final entry in incoming.entries)
      if (!ids.contains(entry['entry_id']) &&
          !_readPages(entry).any(pages.contains))
        entry,
  ];
}

Iterable<(Object?, Object?)> _readPages(Row entry) => [
  for (final reference in entry['references'] as List)
    ((reference as Map)['provider'], reference['provider_id']),
];
