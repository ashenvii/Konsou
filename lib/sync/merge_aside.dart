import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:sqlite3/sqlite3.dart';

import '../data/databases.dart';
import '../data/edit_clock.dart';
import '../data/record_database.dart';
import '../import/import_old_list.dart';
import 'brought_back.dart';
import 'join_choice.dart';
import 'local_record.dart';
import 'merge_records.dart';
import 'packed_record.dart';
import 'sync_record.dart';

/// What one sync moved: the titles that came in and went up, and whether it
/// [changed] anything on this device.
class SyncReport {
  SyncReport({
    required this.cameIn,
    required this.wentUp,
    required this.changed,
    this.news = const {},
  });

  final int cameIn;
  final int wentUp;
  final bool changed;

  /// The entries another device added, or whose status, count or score it
  /// changed. Empty when two lists were put together, as at a sign-in or this
  /// device's first sync: that is no news about a title.
  final Set<String> news;
}

/// The list on this device and the one in Drive, before they are put together
/// for the first time: how many titles each holds, and how many both do.
/// [removed] is how many of the old app's list were removed since and stay
/// out, 0 unless they are most of it: a few were removed on purpose.
typedef ListsMet = ({int here, int onDrive, int onBoth, int removed});

/// Merges Drive's copy into `konsou.db` and gives back the file to send up as
/// the record is then, with the hashes of what is inside both. On an isolate of
/// its own, through drift's `computeWithDatabase`: reading, merging and
/// writing out a big list takes many frames.
Future<
  ({
    SyncReport report,
    int titles,
    String text,
    String hash,
    String? remoteHash,
    bool damaged,
  })
>
mergeAside(
  RecordDatabase record, {
  required String? remoteText,
  required SyncRecord? oldList,
  required bool isNewFile,
  required bool takeDrives,
  required int? bringBackAt,
  required bool isJoined,
  required bool isFirst,
}) => record.computeWithDatabase(
  connect: RecordDatabase.new,
  computation: (record) async {
    final remote = remoteText == null ? null : _unpack(remoteText);
    final file = remote == null ? null : _readRecord(remote);
    var damaged = remoteText != null && file == null;
    var old = oldList;
    if (oldList != null && bringBackAt != null) {
      final here = takeDrives ? SyncRecord() : await readLocalRecord(record);
      old = _bringBack(oldList, here, file, bringBackAt).oldList;
    }
    SyncReport report;
    try {
      report = await _mergeIntoRecord(
        record,
        _putTogether(file, old),
        isNewFile: isNewFile,
        // a list that cannot be read never empties the one here
        takeDrives: takeDrives && !damaged,
        isJoined: isJoined,
        isFirst: isFirst,
      );
    } catch (error) {
      // a copy that reads but cannot be merged or saved is damaged too; a
      // lock or a disk error is this device's, so the run waits instead
      if (file == null || !_isDamage(error)) rethrow;
      damaged = true;
      report = await _mergeIntoRecord(
        record,
        old,
        isNewFile: isNewFile,
        isJoined: isJoined,
        isFirst: isFirst,
      );
    }
    final now = await readLocalRecord(record);
    final text = now.toJson();
    return (
      report: report,
      titles: now.entries.length,
      text: packRecord(text),
      hash: _hashText(text),
      remoteHash: switch (remote ?? remoteText) {
        final text? => _hashText(text),
        null => null,
      },
      damaged: damaged,
    );
  },
);

/// The synced file and the old app's list as one.
SyncRecord? _putTogether(SyncRecord? file, SyncRecord? oldList) =>
    file == null || oldList == null
    ? file ?? oldList
    : mergeRecords(file, oldList);

// after every change the two sides know of, as an edit would be
({SyncRecord oldList, int titles}) _bringBack(
  SyncRecord oldList,
  SyncRecord here,
  SyncRecord? file,
  int now,
) {
  final known = file == null ? here : mergeRecords(here, file);
  final newest = max(known.newestTime, oldList.newestTime);
  return restoreOldTitles(oldList, known, pickEditTime(now, newest));
}

/// How [here] and what Drive holds meet ([ListsMet]), with the old app's list
/// in it, and its removed titles too when they are to [bringBack].
ListsMet compareRecords(
  SyncRecord here,
  SyncRecord? file,
  SyncRecord? oldList, {
  required bool bringBack,
  required int now,
}) {
  final back = oldList == null ? null : _bringBack(oldList, here, file, now);
  final drive =
      _putTogether(file, bringBack ? back?.oldList : oldList) ?? SyncRecord();
  final keptId = mergeRecords(here, drive).foldedInto;
  Set<Object?> idsOf(SyncRecord side) => {
    for (final id in side.entryIds) keptId[id] ?? id,
  };
  return (
    here: here.entries.length,
    onDrive: drive.entries.length,
    onBoth: idsOf(here).intersection(idsOf(drive)).length,
    removed: switch (back?.titles) {
      final titles? when !bringBack && titles * 2 > oldList!.entries.length =>
        titles,
      _ => 0,
    },
  );
}

/// The hash of this device's record as it would go up, worked out on an
/// isolate of its own.
Future<String> hashRecordAside(RecordDatabase record) =>
    record.computeWithDatabase(
      connect: RecordDatabase.new,
      computation: (record) async =>
          _hashText((await readLocalRecord(record)).toJson()),
    );

/// The record in Drive's [file]. A damaged copy reads as nothing, so this
/// device's record replaces it.
SyncRecord? readRemote(String file) => switch (_unpack(file)) {
  final text? => _readRecord(text),
  null => null,
};

String? _unpack(String file) {
  try {
    return unpackRecord(file);
  } on FormatException {
    return null;
  }
}

SyncRecord? _readRecord(String text) {
  try {
    return SyncRecord.fromJson(text);
  } on FormatException {
    return null;
  }
}

/// Merges [remote] into `konsou.db` in one transaction, together with the
/// newest time seen, so the edit clock is right even if the upload fails, and
/// with what the sign-in chose let go once it [isJoined].
Future<SyncReport> _mergeIntoRecord(
  RecordDatabase record,
  SyncRecord? remote, {
  required bool isNewFile,
  required bool isJoined,
  required bool isFirst,
  bool takeDrives = false,
}) => record.transaction(() async {
  final before = await readLocalRecord(record);
  final broughtBack = await readBroughtBack(record);
  final (:local, :merged, :newIds) = switch (remote) {
    null => (local: before, merged: before, newIds: const <String, String>{}),
    // merged with nothing, so its rows come in a merge's order
    final remote when takeDrives => (
      local: SyncRecord(),
      merged: mergeRecords(remote, SyncRecord()),
      newIds: const <String, String>{},
    ),
    final remote => mergeWithDrive(before, remote, broughtBack),
  };
  final changed =
      !identical(merged, before) && merged.toJson() != before.toJson();
  if (changed) {
    final names = newIds.isEmpty
        ? const <String, String>{}
        : await readEntryNames(record);
    await writeLocalRecord(
      record,
      merged,
      names: {
        for (final MapEntry(key: id, value: newId) in newIds.entries)
          newId: ?names[id],
      },
    );
  }
  if (broughtBack.isNotEmpty) await removeBroughtBack(record);
  if (isJoined) await removeJoinChoice(record);
  await saveSeenTime(record, merged.newestTime);
  final localIds = local.entryIds;
  return SyncReport(
    cameIn: merged.entryIds.difference(localIds).length,
    wentUp: isNewFile || remote != null
        ? localIds.difference((remote ?? SyncRecord()).entryIds).length
        : 0,
    changed: changed,
    news: changed && !isFirst && !isJoined && !takeDrives
        ? _findNews(before, merged, newIds)
        : const {},
  );
});

// [newIds] are this device's own entries that came back under another id
Set<String> _findNews(
  SyncRecord before,
  SyncRecord merged,
  Map<String, String> newIds,
) {
  const told = ['status', 'episodes_watched', 'score'];
  final was = {
    for (final entry in before.entries)
      newIds[entry['entry_id']] ?? entry['entry_id']: entry,
  };
  return {
    for (final entry in merged.entries)
      if (switch (was[entry['entry_id']]) {
        null => true,
        final old => told.any((column) => entry[column] != old[column]),
      })
        entry['entry_id']! as String,
  };
}

/// The old app's `list.json` as a record, by importing it into a scratch
/// pair of databases. Its ids come out as `legacy-<anilist id>`, the same as
/// on any device that imported the same list, so nothing doubles.
Future<SyncRecord> readOldDriveList(String json) =>
    openScratch('konsou_old_list', (scratch, _) async {
      await importDriveList(json, scratch);
      return readLocalRecord(scratch.record);
    });

// a field missing or of the wrong type, or a value the schema refuses
bool _isDamage(Object error) {
  final cause = error is DriftRemoteException ? error.remoteCause : error;
  if (cause is TypeError ||
      cause is FormatException ||
      cause is ArgumentError) {
    return true;
  }
  return cause is SqliteException && _refusedCodes.contains(cause.resultCode);
}

// sqlite's constraint and type mismatch codes
const _refusedCodes = {19, 20};

String _hashText(String text) => sha256.convert(utf8.encode(text)).toString();
