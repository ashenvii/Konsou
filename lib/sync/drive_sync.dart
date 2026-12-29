import 'dart:async';
import 'dart:convert';
import 'dart:math';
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
import 'join_choice.dart';
import 'local_record.dart';
import 'merge_records.dart';
import 'packed_record.dart';
import 'sync_errors.dart';
import 'sync_record.dart';

/// Name of the synced file in Drive's app folder.
const recordFileName = 'record.json';

/// The old app's Drive file. Read at a sign-in and whenever the old app has
/// written it again, never written.
const oldListFileName = 'list.json';

// the old app's file as it was last read, by its id and version. It stays on
// this device: not in syncedSettings
const _oldListKey = 'sync.old_list';

/// Where a synced file that could not be read is kept, in the same folder.
const damagedFileName = 'record-damaged.json';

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
    this.titles,
    this.isKnown = true,
  });

  final SyncPhase phase;
  final DateTime? lastSyncedAt;
  final StopReason? stopReason;

  /// How many titles were on this device and in Drive, the same ones, when it
  /// last synced. Null before the first sync since the start.
  final int? titles;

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

/// Keeps the record the same on every device through `record.json` in the
/// user's Drive app folder: download when Drive has a new version, merge,
/// write locally, upload when the merge changed something.
class DriveSync {
  DriveSync({
    required this.record,
    required this.drive,
    required this.signIn,
    this.beforeLateReplace,
    DateTime Function()? now,
    Timer Function(Duration delay, void Function() callback)? startTimer,
  }) : _now = now ?? DateTime.now,
       _startTimer = startTimer ?? Timer.new;

  final RecordDatabase record;
  final DriveClient drive;
  final GoogleSignIn signIn;

  /// Saves the list here before Drive's takes its place later than the user
  /// asked for it: what was changed meanwhile can be gone back to.
  final Future<void> Function()? beforeLateReplace;
  final DateTime Function() _now;
  final Timer Function(Duration delay, void Function() callback) _startTimer;
  final _backoff = Backoff(longest: NetTimings.syncBackoffLongest);
  final _statuses = StreamController<SyncStatus>.broadcast();
  // heard at once, so whoever waits for a run finds its news already told
  final _merges = StreamController<SyncReport>.broadcast(sync: true);
  var _status = const SyncStatus(SyncPhase.off, isKnown: false);
  Future<SyncReport?>? _running;
  var _runAgain = false;
  Timer? _changeTimer;
  Timer? _lookTimer;
  DateTime? _usedAt;
  DateTime? _quickUntil;
  var _looking = false;
  var _failedLooks = 0;
  Timer? _retryTimer;

  // set by a sign-in until a sync has gone through: the old app's file is
  // read too
  var _joining = false;

  // whether what a sign-in chose is left from an earlier try or start
  var _isLateJoin = true;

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

  /// Looks at the list in Drive without changing it or the one here, with a
  /// sign-in that may not be kept yet. With [bringBack] as if the removed
  /// titles of the old app's list were there again.
  Future<ListsMet> compareLists({bool bringBack = false}) async {
    final drive = this.drive.withTokens(signIn.joiningToken);
    final file = await drive.findFile(recordFileName);
    final text = file == null ? null : await drive.downloadFile(file.id);
    final oldList = await _readOldList(
      drive,
      await drive.findFile(oldListFileName, newest: true),
    );
    final now = _now().millisecondsSinceEpoch;
    return record.computeWithDatabase(
      connect: RecordDatabase.new,
      computation: (record) async => _compare(
        await readLocalRecord(record),
        text == null ? null : _readRemote(text),
        oldList,
        bringBack: bringBack,
        now: now,
      ),
    );
  }

  /// Keeps the sign-in, and how its first sync puts the lists together. With
  /// [takeDrives] the list in Drive takes the place of the one here, in one
  /// step once it is all downloaded. With [bringBack] the titles of the old
  /// app's list that were removed since come back, on every device.
  Future<void> keepJoin({
    bool takeDrives = false,
    bool bringBack = false,
  }) async {
    final email = await signIn.readJoiningEmail();
    if (email == null) return;
    // saved first: a kept sign-in without it would put the lists together
    await saveJoinChoice(record, email, (
      takeDrives: takeDrives,
      bringBack: bringBack,
    ));
    _isLateJoin = false;
    await signIn.keep();
  }

  /// The first sync after [keepJoin].
  Future<SyncReport?> join() async {
    _joining = true;
    // one begun under the sign-in before ends without a report
    await _running;
    return run();
  }

  /// Call after every change to the record; syncs once the changes stop.
  void noteChange() {
    _lookQuickly();
    _changeTimer?.cancel();
    _changeTimer = _startTimer(NetTimings.syncChangeDelay, run);
  }

  /// Asks Drive now and again whether another device changed the list, until
  /// [stopLooking]: every [NetTimings.syncQuickLookGap] while the app is used
  /// or news came in lately, else every [NetTimings.syncLookGap]. For while
  /// the app is on screen.
  void startLooking() {
    _lookQuickly();
    _lookLater();
  }

  /// Call whenever the pointer or a key is used. What Drive has waits until
  /// they have rested for [NetTimings.syncUseRest].
  void noteUse() {
    _usedAt = _now();
    final wasQuick = _isQuick;
    _lookQuickly();
    // else the first look after a pause would take the long gap
    if (!wasQuick && _lookTimer != null) _lookLater();
  }

  void _lookQuickly() => _quickUntil = _now().add(NetTimings.syncQuickFor);

  bool get _isQuick => _quickUntil?.isAfter(_now()) ?? false;

  // a clock set back does not count as use
  bool get _isInUse => switch (_usedAt) {
    final at? => _now().difference(at).abs() < NetTimings.syncUseRest,
    null => false,
  };

  void _lookLater([Duration? gap]) {
    _lookTimer?.cancel();
    _lookTimer = _startTimer(
      gap ?? (_isQuick ? NetTimings.syncQuickLookGap : NetTimings.syncLookGap),
      () {
        if (_isInUse) return _lookLater(NetTimings.syncUseRest);
        _lookLater();
        unawaited(look());
      },
    );
  }

  void stopLooking() {
    _lookTimer?.cancel();
    _lookTimer = null;
  }

  /// Syncs if Drive has something new, and shows nothing if it does not. A
  /// lost connection counts from the second time it does not answer.
  Future<void> look() async {
    if (_looking || !_isResting) return;
    _looking = true;
    var due = false;
    try {
      final device = await readDevice(record);
      due =
          await _hasChanged(device.driveVersion) ||
          await _hasChanged(await record.readSetting(_oldListKey));
      _failedLooks = 0;
    } catch (error) {
      log('sync', 'look failed: ${error.runtimeType}');
      due = ++_failedLooks > 1;
    } finally {
      _looking = false;
    }
    if (!_isResting) return;
    if (due) {
      // what is being changed there has more to come
      if (_failedLooks == 0) _lookQuickly();
      _failedLooks = 0;
      await run();
      return;
    }
    if (_failedLooks > 0) return;
    // the screen says it by the minute, so it is not told of every look
    final last = _status.lastSyncedAt;
    if (last != null &&
        _now().difference(last).abs() < NetTimings.syncLookGap) {
      return;
    }
    _setStatus(
      SyncStatus(
        SyncPhase.synced,
        lastSyncedAt: _now(),
        titles: _status.titles,
      ),
    );
  }

  bool get _isResting => _running == null && _status.phase == SyncPhase.synced;

  // [seen] is a file's id and version; null for one that was never there
  Future<bool> _hasChanged(String? seen) async {
    if (seen == null) return false;
    try {
      return _nameVersion(await drive.readFile(seen.split(' ').first)) != seen;
    } on DriveUnavailable catch (error) {
      if (error.statusCode == 404) return true;
      rethrow;
    }
  }

  /// When the user comes back to the app: looks for what other devices
  /// changed, and tries a lost connection or a full Drive again at once.
  Future<void> runOnReturn() async {
    if (_running != null) return;
    if (_isResting) return look();
    final due = switch (_status) {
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
    stopLooking();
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
      _joining = false;
      _setStatus(const SyncStatus(SyncPhase.off));
      return null;
    }
    try {
      _setStatus(
        SyncStatus(
          SyncPhase.syncing,
          lastSyncedAt: _status.lastSyncedAt ?? await _readLastSync(),
          titles: _status.titles,
          // the cloud still says stopped during a new try, and has to say why
          stopReason: _status.stopReason,
        ),
      );
      final report = await _syncWithDrive(session);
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
    // what the sign-in chose is carried out by a later try from here on
    if (session == signIn.session) _isLateJoin = true;
    return null;
  }

  // the last run of the app may have been the one that synced
  Future<DateTime?> _readLastSync() async {
    final at = (await readDevice(record)).lastSyncedAt;
    return at == null ? null : DateTime.fromMillisecondsSinceEpoch(at);
  }

  // [session] is the sign-in the run began under: it ends with it, and never
  // goes on in another account's Drive
  Future<SyncReport> _syncWithDrive(int session) async {
    void checkSession() {
      if (session != signIn.session) throw SignInNeeded();
    }

    final drive = this.drive.withTokens(({refused}) async {
      checkSession();
      return signIn.accessToken(refused: refused);
    });
    final email = await signIn.readEmail();
    final choice = email == null ? null : await readJoinChoice(record, email);
    final device = await readDevice(record);
    final file = await drive.findFile(recordFileName);
    // the id as well as the version: another account or a recreated file
    // can sit at the same version number
    final fileVersion = file == null ? null : _nameVersion(file);
    String? remoteText;
    SyncRecord? oldList;
    final takeDrives = choice?.takeDrives ?? false;
    final bringBack = choice?.bringBack ?? false;
    // the old app may go on writing its file on another device
    final oldFile = await drive.findFile(oldListFileName, newest: true);
    final oldVersion = oldFile == null ? null : _nameVersion(oldFile);
    final isOldNews = oldVersion != await record.readSetting(_oldListKey);
    if (file == null || _joining || isOldNews) {
      oldList = await _readOldList(drive, oldFile);
    }
    if (file != null && (takeDrives || fileVersion != device.driveVersion)) {
      remoteText = await drive.downloadFile(file.id);
    }

    if (takeDrives && _isLateJoin) await beforeLateReplace?.call();
    checkSession();
    final (
      :report,
      :titles,
      :text,
      :hash,
      :remoteHash,
      :damaged,
    ) = await _mergeAside(
      record,
      remoteText: remoteText,
      oldList: oldList,
      isNewFile: file == null,
      takeDrives: takeDrives,
      bringBackAt: bringBack ? _now().millisecondsSinceEpoch : null,
      isJoined: choice != null,
      isFirst: device.driveVersion == null,
    );
    if (!_merges.isClosed) _merges.add(report);
    if (damaged && remoteText != null) {
      // kept beside it before it is written over: it may still be of use
      log('sync', 'the file in drive is damaged, a copy of it stays there');
      await drive.createFile(damagedFileName, remoteText);
    }
    final driveHash = remoteHash ?? device.driveHash;
    var newVersion = fileVersion;
    if (file == null) {
      final created = await drive.createFile(recordFileName, text);
      newVersion = _nameVersion(created);
    } else if (hash != driveHash) {
      final updated = await drive.updateFile(file.id, text);
      newVersion = _nameVersion(updated);
    }

    _joining = false;
    if (isOldNews) await _saveOldVersion(oldVersion);
    final syncedAt = _now();
    await _updateDevice(
      device,
      DeviceCompanion(
        driveVersion: Value(newVersion),
        driveHash: Value(hash),
        lastSyncedAt: Value(syncedAt.millisecondsSinceEpoch),
      ),
    );
    _setStatus(
      SyncStatus(SyncPhase.synced, lastSyncedAt: syncedAt, titles: titles),
    );
    return report;
  }

  // a file that is gone, or another account's, is not looked for any more
  Future<void> _saveOldVersion(String? version) => version == null
      ? (record.delete(
          record.setting,
        )..where((setting) => setting.key.equals(_oldListKey))).go()
      : record.writeSetting(_oldListKey, version, 0);

  Future<SyncRecord?> _readOldList(DriveClient drive, DriveFile? file) async {
    if (file == null) return null;
    try {
      final list = await _readOldDriveList(await drive.downloadFile(file.id));
      log('sync', 'the old list in drive has ${list.entries.length} titles');
      return list;
    } on ImportRefused {
      log('sync', 'the old list in drive could not be read');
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
        titles: _status.titles,
        stopReason: reason,
      ),
    );
  }

  void _wait() {
    _setStatus(
      SyncStatus(
        SyncPhase.waiting,
        lastSyncedAt: _status.lastSyncedAt,
        titles: _status.titles,
      ),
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

/// Merges Drive's copy into `konsou.db` and gives back the file to send up as
/// the record is then, with the hashes of what is inside both. On an isolate of its own, through drift's
/// `computeWithDatabase`: reading, merging and writing out a big list takes
/// many frames.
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
_mergeAside(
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

ListsMet _compare(
  SyncRecord here,
  SyncRecord? file,
  SyncRecord? oldList, {
  required bool bringBack,
  required int now,
}) {
  final back = oldList == null ? null : _bringBack(oldList, here, file, now);
  final drive =
      _putTogether(file, bringBack ? back?.oldList : oldList) ?? SyncRecord();
  final keptId = {
    for (final row in mergeRecords(here, drive).aliases)
      row['alias_id']: row['entry_id'],
  };
  Set<Object?> idsOf(SyncRecord side) => {
    for (final id in _readEntryIds(side)) keptId[id] ?? id,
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

String _nameVersion(DriveFile file) => '${file.id} ${file.version}';

Future<String> _hashRecordAside(RecordDatabase record) =>
    record.computeWithDatabase(
      connect: RecordDatabase.new,
      computation: (record) async =>
          _hashText((await readLocalRecord(record)).toJson()),
    );

/// A damaged copy reads as nothing, so this device's record replaces it.
SyncRecord? _readRemote(String file) => switch (_unpack(file)) {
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
  if (isJoined) await removeJoinChoice(record);
  await saveSeenTime(record, merged.newestTime);
  final localIds = _readEntryIds(local);
  return SyncReport(
    cameIn: _readEntryIds(merged).difference(localIds).length,
    wentUp: isNewFile || remote != null
        ? localIds.difference(_readEntryIds(remote ?? SyncRecord())).length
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
