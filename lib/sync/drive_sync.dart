import 'dart:async';

import 'package:drift/drift.dart';

import '../data/edit_clock.dart';
import '../data/record_database.dart';
import '../import/import_old_list.dart';
import '../net/backoff.dart';
import '../net/log.dart';
import '../net/net_timings.dart';
import 'drive_client.dart';
import 'google_sign_in.dart';
import 'join_choice.dart';
import 'local_record.dart';
import 'merge_aside.dart';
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
      computation: (record) async => compareRecords(
        await readLocalRecord(record),
        text == null ? null : readRemote(text),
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
    if (await hashRecordAside(record) == device.driveHash) return;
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
    ) = await mergeAside(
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
      ? record.removeSetting(_oldListKey)
      : record.writeSetting(_oldListKey, version, 0);

  Future<SyncRecord?> _readOldList(DriveClient drive, DriveFile? file) async {
    if (file == null) return null;
    try {
      final list = await readOldDriveList(await drive.downloadFile(file.id));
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
    _moveTo(SyncPhase.stopped, reason);
  }

  void _wait() {
    _moveTo(SyncPhase.waiting);
    final wait = _backoff.next();
    log('sync', 'trying again in ${wait.inSeconds} s');
    _retryTimer = _startTimer(wait, run);
  }

  void _moveTo(SyncPhase phase, [StopReason? stopReason]) => _setStatus(
    SyncStatus(
      phase,
      lastSyncedAt: _status.lastSyncedAt,
      titles: _status.titles,
      stopReason: stopReason,
    ),
  );

  void _setStatus(SyncStatus status) {
    _status = status;
    if (!_statuses.isClosed) _statuses.add(status);
  }
}

String _nameVersion(DriveFile file) => '${file.id} ${file.version}';
