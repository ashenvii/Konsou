import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:http/http.dart' as http;

import '../net/log.dart';
import '../net/net_timings.dart';
import 'check_signature.dart';
import 'compare_versions.dart';
import 'latest_release.dart';

/// How far an update is.
enum UpdatePhase { idle, checking, downloading, ready, failed }

/// Where updates stand: the newer [version] while one downloads or is ready,
/// and when GitHub last [checkedAt] answered.
class UpdateStatus {
  const UpdateStatus(this.phase, {this.version, this.checkedAt});

  final UpdatePhase phase;
  final String? version;
  final DateTime? checkedAt;
}

/// Starts [installer] with [arguments] so that it outlives Konsou.
typedef StartInstaller = Future<void> Function(
  File installer,
  List<String> arguments,
);

/// Looks for a newer Konsou, downloads its installer, checks who signed it
/// and runs it once Konsou closes.
class AppUpdater {
  AppUpdater({
    required this.client,
    required this.folder,
    required this.version,
    required this.startInstaller,
    this.publicKey = releaseKey,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final http.Client client;

  /// Where installers are kept until they have run.
  final Directory folder;

  /// The version running now.
  final String version;
  final StartInstaller startInstaller;
  final String publicKey;
  final DateTime Function() _now;

  final _statuses = StreamController<UpdateStatus>.broadcast();
  var _status = const UpdateStatus(UpdatePhase.idle);
  Timer? _next;
  Release? _ready;
  Future<void>? _running;
  var _reopens = false;

  /// Nothing larger is taken for an installer.
  static const mostBytes = 300 * 1024 * 1024;

  UpdateStatus get status => _status;

  Stream<UpdateStatus> get statuses => _statuses.stream;

  /// Checks now and then once a day.
  void start() {
    unawaited(check());
    _next = Timer.periodic(NetTimings.updateCheckGap, (_) => check());
  }

  void dispose() {
    _next?.cancel();
    _statuses.close();
  }

  /// Looks for a newer version and gets it. One look at a time.
  Future<void> check() =>
      _running ??= _check().whenComplete(() => _running = null);

  Future<void> _check() async {
    // one that is ready stays so while a newer one is looked for
    if (_ready == null) _show(UpdatePhase.checking);
    try {
      final release = await _findNewer();
      final checkedAt = _now();
      if (release == null || release.version == _ready?.version) {
        if (_ready == null) await _removeOthers();
        _settle(checkedAt);
        return;
      }
      if (_ready == null) {
        _show(
          UpdatePhase.downloading,
          version: release.version,
          checkedAt: checkedAt,
        );
      }
      await _fetch(release);
      _ready = release;
      log('update', '${release.version} is ready');
      _settle(checkedAt);
    } catch (error) {
      // offline is the usual reason, and nothing here may stop the app
      logWarning('update', 'check failed: ${_explain(error)}');
      if (_ready == null) {
        _show(UpdatePhase.failed);
      } else {
        _settle(_status.checkedAt);
      }
    }
  }

  void _settle(DateTime? checkedAt) => _show(
    _ready == null ? UpdatePhase.idle : UpdatePhase.ready,
    version: _ready?.version,
    checkedAt: checkedAt,
  );

  void _show(UpdatePhase phase, {String? version, DateTime? checkedAt}) {
    if (_statuses.isClosed) return;
    _status = UpdateStatus(
      phase,
      version: version,
      checkedAt: checkedAt ?? _status.checkedAt,
    );
    _statuses.add(_status);
  }

  Future<Release?> _findNewer() async {
    final answer = await client
        .get(latestReleaseUrl)
        .timeout(NetTimings.requestTimeout);
    if (answer.statusCode != 200) throw _BadAnswer(answer.statusCode);
    final release = parseLatestRelease(utf8.decode(answer.bodyBytes));
    if (release == null || !isNewerVersion(release.version, version)) {
      return null;
    }
    return release;
  }

  File _fileOf(Release release) => File(
    '${folder.path}${Platform.pathSeparator}'
    '${formatInstallerName(release.version)}',
  );

  Future<void> _fetch(Release release) async {
    final file = _fileOf(release);
    await folder.create(recursive: true);
    await _removeOthers(file);
    if (await file.exists()) {
      try {
        return await _checkFile(file, release);
      } on SignatureRefused {
        await file.delete();
      }
    }
    final part = File('${file.path}.part');
    try {
      await _download(release.installer, part);
      await _checkFile(part, release);
      await part.rename(file.path);
    } finally {
      if (await part.exists()) await part.delete();
    }
  }

  // an installer that has run, and what a closed app left half done
  Future<void> _removeOthers([File? keep]) async {
    if (!await folder.exists()) return;
    final ready = _ready;
    final kept = {?keep?.path, if (ready != null) _fileOf(ready).path};
    await for (final file in folder.list()) {
      if (file is! File || kept.contains(file.path)) continue;
      try {
        await file.delete();
      } on FileSystemException {
        // still open; the next check tries again
      }
    }
  }

  Future<void> _download(Uri from, File to) async {
    final answer = await client
        .send(http.Request('GET', from))
        .timeout(NetTimings.requestTimeout);
    if (answer.statusCode != 200) throw _BadAnswer(answer.statusCode);
    final sink = await to.open(mode: FileMode.write);
    var bytes = 0;
    try {
      await for (final piece in answer.stream.timeout(
        NetTimings.requestTimeout,
      )) {
        bytes += piece.length;
        if (bytes > mostBytes) throw const SignatureRefused('too large');
        await sink.writeFrom(piece);
      }
    } finally {
      await sink.close();
    }
  }

  // hashing an installer would hold up the screen, so on its own isolate
  Future<void> _checkFile(File file, Release release) {
    final path = file.path;
    final signature = release.signature;
    final name = formatInstallerName(release.version);
    final key = publicKey;
    return Isolate.run(
      () => checkSignature(
        File(path),
        signature: signature,
        publicKey: key,
        name: name,
      ),
    );
  }

  /// Has Konsou open again once the update is in, for a restart now. False
  /// when what is on the disk is no longer the signed installer; it is
  /// fetched again.
  Future<bool> prepareRestart() async {
    final release = _ready;
    if (release == null) return false;
    try {
      await _checkFile(_fileOf(release), release);
    } catch (error) {
      logWarning('update', 'cannot restart: ${_explain(error)}');
      _ready = null;
      unawaited(check());
      return false;
    }
    return _reopens = true;
  }

  /// Whether closing now installs an update.
  bool get installsOnClose => _ready != null;

  /// Starts the installer of an update that is ready, which waits for Konsou
  /// to be gone. Called last, when everything is saved.
  Future<void> installOnClose() async {
    final release = _ready;
    if (release == null) return;
    final file = _fileOf(release);
    // it may have been on the disk for days
    await _checkFile(file, release);
    await startInstaller(file, ['/S', '/UPDATE', if (_reopens) '/R']);
  }
}

class _BadAnswer implements Exception {
  const _BadAnswer(this.status);

  final int status;
}

String _explain(Object error) => switch (error) {
  _BadAnswer(:final status) => 'answer $status',
  SignatureRefused(:final reason) => 'refused, $reason',
  FileSystemException(:final osError) => 'file ${osError?.errorCode}',
  _ => '${error.runtimeType}',
};
