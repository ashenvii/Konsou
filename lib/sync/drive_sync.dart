import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:drift/drift.dart';
import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:sqlite3/sqlite3.dart';

import '../data/databases.dart';
import '../data/edit_clock.dart';
import '../data/record_database.dart';
import '../import/import_old_list.dart';
import '../net/backoff.dart';
import '../net/log.dart';
import '../net/net_timings.dart';
import 'brought_back.dart';
import 'drive_client.dart';
import 'google_sign_in.dart';
import 'local_record.dart';
import 'sync_errors.dart';
import 'sync_record.dart';

/// Name of the synced file in Drive's app folder.
const recordFileName = 'record.json';

/// The old app's Drive file. Read once when there is no `record.json` yet,
/// never written.
const oldListFileName = 'list.json';

/// Where sync stands.
enum SyncPhase { off, syncing, synced, waiting, stopped }

/// Why sync stopped.
enum StopReason { updateKonsou, signInAgain, driveFull }

/// Sync's phase, last sync time and stop reason.
class SyncStatus {
  const SyncStatus(
    this.phase, {
    this.lastSyncedAt,
    this.stopReason,
    this.isKnown = true,
  });

  final SyncPhase phase;
  final DateTime? lastSyncedAt;
  final StopReason? stopReason;

  /// False until the first run has looked for a sign-in.
  final bool isKnown;
}

/// What one sync moved: the titles that came in and went up, and whether it
/// [changed] anything on this device.
class SyncReport {
  SyncReport({
    required this.cameIn,
    required this.wentUp,
    required this.changed,
  });

  final int cameIn;
  final int wentUp;
  final bool changed;
}

/// Keeps the record the same on every device through `record.json` in the
/// user's Drive app folder: download when Drive has a new version, merge,
/// write locally, upload when the merge changed something.
class DriveSync {
  DriveSync({
    required this.record,
    required this.drive,
    required this.signIn,
    DateTime Function()? now,
    Timer Function(Duration delay, void Function() callback)? startTimer,
  }) : _now = now ?? DateTime.now,
       _startTimer = startTimer ?? Timer.new;

  final RecordDatabase record;
  final DriveClient drive;
  final GoogleSignIn signIn;
  final DateTime Function() _now;
  final Timer Function(Duration delay, void Function() callback) _startTimer;
  final _backoff = Backoff();
  final _statuses = StreamController<SyncStatus>.broadcast();
  // heard at once, so whoever waits for a run finds its news already told
  final _merges = StreamController<SyncReport>.broadcast(sync: true);
  var _status = const SyncStatus(SyncPhase.off, isKnown: false);
  Future<SyncReport?>? _running;
  var _runAgain = false;
  Timer? _changeTimer;
  Timer? _retryTimer;

  SyncStatus get status => _status;
  Stream<SyncStatus> get statuses => _statuses.stream;

  /// What each merge brought, once it is saved here and before anything goes
  /// up.
  Stream<SyncReport> get merges => _merges.stream;

  /// Syncs now, or once more right after the sync already running.
  Future<SyncReport?> run() {
    final running = _running;
    if (running != null) {
      _runAgain = true;
      return running;
    }
    final next = _runOnce().whenComplete(() {
      _running = null;
      if (_runAgain) {
        _runAgain = false;
        unawaited(
          run().catchError((Object error) {
            log('sync', 'run failed: ${error.runtimeType}');
            return null;
          }),
        );
      }
    });
    _running = next;
    return next;
  }

  /// Call after every change to the record; syncs once the changes stop.
  void noteChange() {
    _changeTimer?.cancel();
    _changeTimer = _startTimer(NetTimings.syncChangeDelay, run);
  }

  /// When the user comes back to the app: syncs what other devices changed,
  /// and tries a lost connection or a full Drive again at once. Not when one
  /// runs or the last one is just done.
  Future<void> runOnReturn() async {
    if (_running != null) return;
    final due = switch (_status) {
      // a clock set back must not hold it up
      SyncStatus(phase: SyncPhase.synced, :final lastSyncedAt?) =>
        _now().difference(lastSyncedAt).abs() >= NetTimings.syncReturnGap,
      SyncStatus(phase: SyncPhase.waiting) => true,
      SyncStatus(phase: SyncPhase.stopped, stopReason: StopReason.driveFull) =>
        true,
      _ => false,
    };
    if (due) await run();
  }

  /// On Close, and when a phone's app is left: syncs only when something is
  /// not on Drive yet, after any run already going, and is waited for no
  /// longer than [NetTimings.syncCloseLimit] so Close always quits.
  Future<void> runBeforeClose() async {
    try {
      await _syncBeforeClose().timeout(
        NetTimings.syncCloseLimit,
        onTimeout: () {},
      );
    } catch (error) {
      log('sync', 'close sync failed: ${error.runtimeType}');
    }
  }

  Future<void> _syncBeforeClose() async {
    await _running;
    if (_status.phase == SyncPhase.stopped || !await signIn.isSignedIn()) {
      return;
    }
    final device = await readDevice(record);
    if (await _hashRecordAside(record) == device.driveHash) return;
    _changeTimer?.cancel();
    await run();
  }

  void dispose() {
    _changeTimer?.cancel();
    _retryTimer?.cancel();
    _statuses.close();
    _merges.close();
  }

  Future<SyncReport?> _runOnce() async {
    _retryTimer?.cancel();
    final session = signIn.session;
    final bool signedIn;
    try {
      signedIn = await signIn.isSignedIn();
    } catch (error) {
      // a key store that cannot be read holds no sign-in this device can use
      log('sync', 'token read failed: ${error.runtimeType}');
      _stop(StopReason.signInAgain);
      return null;
    }
    if (!signedIn) {
      _setStatus(const SyncStatus(SyncPhase.off));
      return null;
    }
    try {
      _setStatus(
        SyncStatus(
          SyncPhase.syncing,
          lastSyncedAt: _status.lastSyncedAt ?? await _readLastSync(),
          // the cloud still says stopped during a new try, and has to say why
          stopReason: _status.stopReason,
        ),
      );
      final report = await _syncWithDrive();
      _backoff.reset();
      return report;
    } on NewerFormat {
      _stop(StopReason.updateKonsou);
    } on SignInNeeded {
      // signed out while it ran: nothing has stopped
      if (session != signIn.session) {
        _setStatus(const SyncStatus(SyncPhase.off));
      } else {
        _stop(StopReason.signInAgain);
      }
    } on DriveFull {
      _stop(StopReason.driveFull);
    } on DriveUnavailable catch (error) {
      log('sync', 'drive unavailable: ${error.statusCode ?? 'no answer'}');
      _wait();
    } catch (error) {
      // anything else must not leave the icon on syncing; try again later
      log('sync', 'failed: ${error.runtimeType}');
      _wait();
    }
    return null;
  }

  // the last run of the app may have been the one that synced
  Future<DateTime?> _readLastSync() async {
    final at = (await readDevice(record)).lastSyncedAt;
    return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
  }

  Future<SyncReport> _syncWithDrive() async {
    final device = await readDevice(record);
    final file = await drive.findFile(recordFileName);
    // the id as well as the version: another account or a recreated file
    // can sit at the same version number
    final fileVersion = file == null ? null : '${file.id} ${file.version}';
    String? remoteText;
    SyncRecord? oldList;
    if (file == null) {
      oldList = await _readOldList();
    } else if (fileVersion != device.driveVersion) {
      remoteText = await drive.downloadFile(file.id);
    }

    final (:report, :text, :hash, :remoteHash) = await _mergeAside(
      record,
      remoteText: remoteText,
      oldList: oldList,
      isNewFile: file == null,
    );
    if (!_merges.isClosed) _merges.add(report);
    final driveHash = remoteHash ?? device.driveHash;
    var newVersion = fileVersion;
    if (file == null) {
      final created = await drive.createFile(recordFileName, text);
      newVersion = '${created.id} ${created.version}';
    } else if (hash != driveHash) {
      final updated = await drive.updateFile(file.id, text);
      newVersion = '${updated.id} ${updated.version}';
    }

    final syncedAt = _now();
    await _updateDevice(
      device,
      DeviceCompanion(
        driveVersion: Value(newVersion),
        driveHash: Value(hash),
        lastSyncedAt: Value(syncedAt.millisecondsSinceEpoch),
      ),
    );
    _setStatus(SyncStatus(SyncPhase.synced, lastSyncedAt: syncedAt));
    return report;
  }

  Future<SyncRecord?> _readOldList() async {
    final old = await drive.findFile(oldListFileName);
    if (old == null) return null;
    try {
      return await _readOldDriveList(await drive.downloadFile(old.id));
    } on ImportRefused {
      return null;
    }
  }

  Future<void> _updateDevice(Device device, DeviceCompanion changes) =>
      (record.update(
        record.device,
      )..where((row) => row.deviceId.equals(device.deviceId))).write(changes);

  void _stop(StopReason reason) {
    log('sync', 'stopped: ${reason.name}');
    _setStatus(
      SyncStatus(
        SyncPhase.stopped,
        lastSyncedAt: _status.lastSyncedAt,
        stopReason: reason,
      ),
    );
  }

  void _wait() {
    _setStatus(
      SyncStatus(SyncPhase.waiting, lastSyncedAt: _status.lastSyncedAt),
    );
    final wait = _backoff.next();
    log('sync', 'trying again in ${wait.inSeconds} s');
    _retryTimer = _startTimer(wait, run);
  }

  void _setStatus(SyncStatus status) {
    _status = status;
    if (!_statuses.isClosed) _statuses.add(status);
  }
}

/// Merges Drive's copy into `konsou.db` and gives back the record's text as it
/// is then, with the hashes of both. On an isolate of its own, through drift's
/// `computeWithDatabase`: reading, merging and writing out a big list takes
/// many frames.
Future<({SyncReport report, String text, String hash, String? remoteHash})>
_mergeAside(
  RecordDatabase record, {
  required String? remoteText,
  required SyncRecord? oldList,
  required bool isNewFile,
}) => record.computeWithDatabase(
  connect: RecordDatabase.new,
  computation: (record) async {
    final remote = remoteText == null ? oldList : _readRemote(remoteText);
    SyncReport report;
    try {
      report = await _mergeIntoRecord(record, remote, isNewFile: isNewFile);
    } catch (error) {
      // a copy that reads but cannot be merged or saved is damaged too; a
      // lock or a disk error is this device's, so the run waits instead
      if (remote == null || !_isDamage(error)) rethrow;
      report = await _mergeIntoRecord(record, null, isNewFile: isNewFile);
    }
    final text = (await readLocalRecord(record)).toJson();
    return (
      report: report,
      text: text,
      hash: _hashText(text),
      remoteHash: remoteText == null ? null : _hashText(remoteText),
    );
  },
);

Future<String> _hashRecordAside(RecordDatabase record) =>
    record.computeWithDatabase(
      connect: RecordDatabase.new,
      computation: (record) async =>
          _hashText((await readLocalRecord(record)).toJson()),
    );

/// A damaged copy reads as nothing, so this device's record replaces it.
SyncRecord? _readRemote(String text) {
  try {
    return SyncRecord.fromJson(text);
  } on FormatException {
    return null;
  }
}

/// Merges [remote] into `konsou.db` in one transaction, together with the
/// newest time seen, so the edit clock is right even if the upload fails.
Future<SyncReport> _mergeIntoRecord(
  RecordDatabase record,
  SyncRecord? remote, {
  required bool isNewFile,
}) => record.transaction(() async {
  final before = await readLocalRecord(record);
  final broughtBack = await readBroughtBack(record);
  final (:local, :merged, :newIds) = remote == null
      ? (local: before, merged: before, newIds: const <String, String>{})
      : mergeWithDrive(before, remote, broughtBack);
  final changed = merged.toJson() != before.toJson();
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
  await saveSeenTime(record, merged.newestTime);
  final localIds = _readEntryIds(local);
  return SyncReport(
    cameIn: _readEntryIds(merged).difference(localIds).length,
    wentUp: isNewFile || remote != null
        ? localIds.difference(_readEntryIds(remote ?? SyncRecord())).length
        : 0,
    changed: changed,
  );
});

/// The old app's `list.json` as a record, by importing it into a scratch
/// pair of databases. Its ids come out as `legacy-<anilist id>`, the same as
/// on any device that imported the same list, so nothing doubles.
Future<SyncRecord> _readOldDriveList(String json) async {
  final folder = await Directory.systemTemp.createTemp('konsou_old_list');
  final scratch = await openDatabases(folder);
  try {
    await importDriveList(json, scratch);
    return await readLocalRecord(scratch.record);
  } finally {
    await scratch.close();
    await folder.delete(recursive: true);
  }
}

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

Set<Object?> _readEntryIds(SyncRecord record) => {
  for (final entry in record.entries) entry['entry_id'],
};

String _hashText(String text) => sha256.convert(utf8.encode(text)).toString();
