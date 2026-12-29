import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../covers/cover_store.dart';
import '../covers/cover_trickle.dart';
import '../data/databases.dart';
import '../mal/detail_request.dart';
import '../mal/franchise_scan.dart';
import '../mal/matching.dart';
import '../mal/request_gate.dart';
import '../mal/search_request.dart';
import '../mal/trickle.dart';
import '../data/local_copies.dart';
import '../net/log.dart';
import '../net/net_timings.dart';
import '../sync/drive_client.dart';
import '../sync/drive_sync.dart';
import '../sync/google_sign_in.dart';
import '../sync/merge_aside.dart' show SyncReport;
import '../update/app_updater.dart';
import 'daily_copy.dart';
import 'file_windows.dart';
import 'keys.dart';
import 'load_progress.dart';

/// Every long-lived service: databases, MAL, covers, sync and the scan.
class Services {
  Services({
    required this.databases,
    required this.keys,
    required this.coversFolder,
    required http.Client client,
    required TokenStore tokenStore,
    required this.openBrowser,
    this.openSignIn,
    this.closeSignInTab,
    this.openOverApp,
    this.shareText,
    this.fileWindows,
    this.updater,
    RequestGate? gate,
  }) {
    if (keys.hasGoogle) {
      final signIn = GoogleSignIn(
        clientId: keys.googleClientId,
        clientSecret: keys.googleClientSecret,
        client: client,
        store: tokenStore,
        openBrowser: openSignIn ?? openBrowser,
        comeBack: closeSignInTab,
      );
      sync = DriveSync(
        record: databases.record,
        drive: DriveClient(client: client, accessToken: signIn.accessToken),
        signIn: signIn,
        beforeLateReplace: saveJoinCopy,
      )..merges.listen(_takeMerge);
      this.signIn = signIn;
    }
    if (keys.hasMal) {
      final requestGate = _malGate = gate ?? RequestGate();
      final detailRequest = this.detailRequest = DetailRequest(
        clientId: keys.malClientId,
        client: client,
        gate: requestGate,
        details: databases.details,
      );
      matching = Matching(
        databases: databases,
        searchRequest: SearchRequest(
          clientId: keys.malClientId,
          client: client,
          gate: requestGate,
          details: databases.details,
        ),
        detailRequest: detailRequest,
      );
      trickle = Trickle(
        record: databases.record,
        detailRequest: detailRequest,
        matching: matching!,
        onProgress: () {
          notifyDataChanged();
          _countProgress();
        },
      );
      coverStore = CoverStore(
        databases: databases,
        folder: coversFolder,
        client: client,
        // the image server is not the API: its own, faster gate
        gate: _coverGate = RequestGate(
          name: 'covers',
          gap: NetTimings.coverRequestGap,
          timeout: NetTimings.requestTimeout,
        ),
        onSaved: _coverSaved.add,
      );
      // a saved cover reaches the screen through coverSaved, not a reload
      coverTrickle = CoverTrickle(
        databases: databases,
        store: coverStore!,
        onProgress: _countProgress,
      );
      scan = FranchiseScan(databases: databases, detailRequest: detailRequest);
    }
  }

  final Databases databases;
  final Keys keys;
  final Directory coversFolder;

  /// Where the databases, the copies and the log are.
  Directory get dataFolder => coversFolder.parent;

  /// The system's windows for choosing and saving a file, null when it has
  /// none.
  final FileWindows? fileWindows;

  /// Gets newer versions of Konsou, null when this one was not put in by the
  /// installer: a phone, or a build run from its folder.
  final AppUpdater? updater;

  /// Opens a page in the user's browser: sign-in, and a title's trailers.
  final Future<void> Function(Uri url) openBrowser;

  /// Opens Google's sign-in where [closeSignInTab] can close it again, null
  /// where that is the browser.
  final Future<void> Function(Uri url)? openSignIn;

  /// Brings Konsou back in front once Google has answered, null where it
  /// goes on working behind the browser.
  final Future<void> Function()? closeSignInTab;

  /// Opens a page over Konsou, null where only the browser can.
  final Future<void> Function(Uri url)? openOverApp;

  /// Hands a text to the phone's share panel, null where there is none.
  final Future<void> Function(String text)? shareText;
  GoogleSignIn? signIn;
  DriveSync? sync;
  DetailRequest? detailRequest;
  Matching? matching;
  Trickle? trickle;
  CoverStore? coverStore;
  CoverTrickle? coverTrickle;
  FranchiseScan? scan;
  var _stopped = false;
  final _dataChanged = StreamController<void>.broadcast();
  final _coverSaved = StreamController<int>.broadcast();
  final _screenDataChanged = StreamController<void>.broadcast();

  Stream<void> get dataChanged => _dataChanged.stream;

  void notifyDataChanged() => _dataChanged.add(null);

  Stream<void> get screenDataChanged => _screenDataChanged.stream;

  void notifyScreenDataChanged() => _screenDataChanged.add(null);

  Stream<int> get coverSaved => _coverSaved.stream;

  final _syncedNews = StreamController<Set<String>>.broadcast();

  /// The entries another device added or changed, as each sync brings them.
  Stream<Set<String>> get syncedNews => _syncedNews.stream;

  Future<void> start() => _whileBusy(() async {
    await sync?.run();
    // the load below fetches for what came in too
    _loadAgain = false;
    notifyDataChanged();
    if (_stopped) return;
    await _loadAll(redoDetails: true, redoCovers: true);
    if (_stopped) return;
    log('scan', 'start');
    await scan?.run();
    log('scan', 'finished');
    notifyDataChanged();
  });

  // every sync passes here, whoever started it
  void _takeMerge(SyncReport report) {
    if (!report.changed) return;
    if (report.news.isNotEmpty) _syncedNews.add(report.news);
    notifyScreenDataChanged();
    if (report.cameIn > 0) unawaited(loadNewTitles());
  }

  /// When the window gets the focus, or a phone's app comes back: a sync if
  /// the last one is not just done, and what loading had to skip.
  Future<void> comeBack() async {
    if (_stopped) return;
    _malGate?.tryNow();
    _coverGate?.tryNow();
    await Future.wait([
      ?sync?.runOnReturn(),
      retryLeftBehind(),
      // a Konsou left open for days keeps its daily copies too
      startDailyCopy(dataFolder, DateTime.now()),
    ]);
  }

  /// When a phone's app is left: Android may end it without a word, so what
  /// is not on Drive yet goes up now.
  Future<void> syncBeforeLeaving() async => sync?.runBeforeClose();

  RequestGate? _malGate;
  RequestGate? _coverGate;
  final _loadProgress = StreamController<LoadProgress>.broadcast();
  var _progress = const LoadProgress();
  LoadJob? _loading;
  var _loadedAny = false;

  /// What is loading in the background now, for the wordmark.
  LoadProgress get progress => _progress;

  Stream<LoadProgress> get loadProgress => _loadProgress.stream;

  // details, then covers; the wordmark hears about a job only when it has work
  Future<void> _loadAll({
    required bool redoDetails,
    required bool redoCovers,
  }) async {
    final details = trickle;
    final covers = coverTrickle;
    if (redoDetails && details != null) {
      await _load(LoadJob.details, details.run);
    }
    if (_stopped) return;
    if (redoCovers && covers != null) await _load(LoadJob.covers, covers.run);
    if (_stopped || !_loadedAny) return;
    _loadedAny = false;
    // what failed is tried again later, so not all of it is in
    final left =
        (details?.leftBehind ?? false) || (covers?.leftBehind ?? false);
    _show(LoadProgress(finished: !left));
  }

  Future<void> _load(LoadJob job, Future<void> Function() run) async {
    final counts = await readLoadCounts(databases);
    final count = job == LoadJob.details ? counts.details : counts.covers;
    if (count.done < count.total) {
      _loading = job;
      _loadedAny = true;
      _showCounts(job, counts);
    }
    log('load', '${job.name} start, ${count.done} of ${count.total} done');
    try {
      await run();
    } finally {
      _loading = null;
      log('load', '${job.name} ended');
    }
  }

  var _counting = false;
  var _countAgain = false;

  // how many times longer than a count the next one waits: on a list of
  // thousands a count reads for a fifth of a second, and saves queue behind it
  static const _countRest = 4;

  // one count at a time, so a slow older read never sends the digits back;
  // items done meanwhile get one more count after it
  Future<void> _countProgress() async {
    if (_counting) {
      _countAgain = true;
      return;
    }
    _counting = true;
    try {
      do {
        _countAgain = false;
        final job = _loading;
        if (job == null) return;
        final watch = Stopwatch()..start();
        final counts = await readLoadCounts(databases);
        // the job may have ended while the counts were read
        if (_loading == job) _showCounts(job, counts);
        await Future<void>.delayed(watch.elapsed * _countRest);
      } while (_countAgain);
    } finally {
      _counting = false;
    }
  }

  void _showCounts(
    LoadJob job,
    ({LoadCount details, LoadCount covers}) counts,
  ) {
    final gate = job == LoadJob.details ? _malGate : _coverGate;
    _show(
      LoadProgress(
        job: job,
        waiting: gate?.backingOff ?? false,
        details: counts.details,
        covers: counts.covers,
      ),
    );
  }

  void _show(LoadProgress progress) {
    if (progress == _progress) return;
    _progress = progress;
    _loadProgress.add(progress);
  }

  /// Runs the trickles again for what their last run had to skip. Each title
  /// waits on the gate as usual, so this never floods MAL while the connection
  /// is still down.
  Future<void> retryLeftBehind() async {
    if (_busy || _stopped) return;
    final details = trickle;
    final covers = coverTrickle;
    final redoDetails = details?.leftBehind ?? false;
    if (!redoDetails && !(covers?.leftBehind ?? false)) return;
    await _whileBusy(() async {
      await _loadAll(
        redoDetails: redoDetails,
        redoCovers: redoDetails || (covers?.leftBehind ?? false),
      );
      notifyDataChanged();
    });
  }

  /// Runs [change], a [kind] of change to the whole list, once a copy of the
  /// list as it is now is saved. Then syncs and fetches what new titles lack,
  /// without waiting for either. [reads] is a copy the change needs, which
  /// stays.
  Future<T> changeList<T>(
    ListChange kind,
    Future<T> Function() change, {
    File? reads,
  }) async {
    await saveExtraCopy(dataFolder, DateTime.now(), kind, keep: reads);
    final result = await change();
    notifyDataChanged();
    unawaited(_followChange());
    return result;
  }

  Future<void> _followChange() async {
    try {
      await sync?.run();
      await loadNewTitles();
    } catch (error, stack) {
      logError('load', 'work after a list change failed', error, stack);
    }
  }

  /// A sync ahead of going back to a copy or deleting the library, given up
  /// after a while: offline the change still goes through.
  Future<void> syncBeforeChange() async {
    try {
      await sync?.run().timeout(
        NetTimings.syncRestoreLimit,
        onTimeout: () => null,
      );
    } catch (error) {
      log('sync', 'sync before a list change failed: ${error.runtimeType}');
    }
  }

  /// Fetches details and covers for titles that just came in; after the load
  /// already running, when there is one.
  Future<void> loadNewTitles() async {
    if (_stopped) return;
    if (_busy) {
      _loadAgain = true;
      return;
    }
    await _whileBusy(() async {
      await _loadAll(redoDetails: true, redoCovers: true);
      notifyDataChanged();
      if (_stopped) return;
      // or the seasons that came in stand apart until the next start
      await scan?.placeNewTitles();
      notifyDataChanged();
    });
  }

  var _busy = false;
  var _loadAgain = false;

  Future<void> _whileBusy(Future<void> Function() work) async {
    _busy = true;
    try {
      await work();
    } finally {
      _busy = false;
    }
    if (!_loadAgain) return;
    _loadAgain = false;
    await loadNewTitles();
  }

  Future<void> stop() async {
    _stopped = true;
    trickle?.stop();
    coverTrickle?.stop();
    await coverStore?.saveShown();
    await sync?.runBeforeClose();
    sync?.dispose();
    await _update();
    log('app', 'closing');
    await closeLog();
  }

  /// Saves the list as it is before a sign-in brings in another.
  Future<void> saveJoinCopy() =>
      saveExtraCopy(dataFolder, DateTime.now(), ListChange.join);

  /// Saves the list as it is before a newer Konsou opens it.
  Future<void> saveUpdateCopy() =>
      saveExtraCopy(dataFolder, DateTime.now(), ListChange.update);

  // a failure leaves this version as it is, and the next start tries again
  Future<void> _update() async {
    final updater = this.updater;
    if (updater == null) return;
    try {
      if (!updater.installsOnClose) return;
      await saveUpdateCopy();
      await updater.installOnClose();
      log('update', 'installer started');
    } catch (error) {
      logWarning('update', 'not installed: ${error.runtimeType}');
    } finally {
      updater.dispose();
    }
  }
}
