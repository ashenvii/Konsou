import 'dart:async';
import 'dart:collection';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../net/backoff.dart';
import '../net/log.dart';
import '../net/net_timings.dart';

// flutter's kDebugMode, spelled out since lib/mal stays plain dart
const _debugBuild =
    !bool.fromEnvironment('dart.vm.product') &&
    !bool.fromEnvironment('dart.vm.profile');

/// Who is asking, in the order they are served: [page] is what the user just
/// opened or typed, [screen] is what the cards and strips on show want,
/// [trickle] is the background.
enum Lane { page, screen, trickle }

/// Fake trouble for every gate, set from the gallery to see the app's
/// offline and waiting states. Debug builds only.
enum MalTrouble {
  normal,

  /// Never answers, so each request runs into the timeout.
  slow,
  rateLimited,
  offline,
}

/// Thrown when a queued request is no longer wanted.
class RequestCancelled implements Exception {
  const RequestCancelled();
}

/// Thrown so a screen shows its retry instead of waiting minutes behind the
/// trickle's backoff.
class GateBackingOff implements Exception {
  const GateBackingOff();
}

/// Sends requests one at a time, spaced and timed out, backing off on trouble.
class RequestGate {
  RequestGate({
    this.name = 'mal',
    this.gap = NetTimings.requestGap,
    this.timeout = NetTimings.malRequestTimeout,
    DateTime Function()? now,
    Future<void> Function(Duration duration)? wait,
  }) : _now = now ?? DateTime.now,
       _wait = wait ?? Future<void>.delayed;

  static var trouble = MalTrouble.normal;

  final String name;
  final Duration gap;
  final Duration timeout;
  final DateTime Function() _now;
  final Future<void> Function(Duration duration) _wait;
  final _page = Queue<_Job>();
  final _screen = Queue<_Job>();
  final _trickle = Queue<_Job>();
  var _running = false;
  var _backingOff = false;

  bool get backingOff => _backingOff;
  DateTime? _nextStart;
  var _lastWait = Duration.zero;
  final _backoff = Backoff();

  // cuts the wait before the next request short
  var _wake = Completer<void>();
  DateTime? _triedAt;

  // where the wait stood before [tryNow] cut it short, to go back to
  DateTime? _heldStart;

  // MAL itself said to ask less
  var _isTooOften = false;

  /// Cuts a long wait after a lost connection short for one request, since
  /// the user is here and the line may be back; at most once per
  /// [NetTimings.backoffFirst], and not when MAL was asked too often. Whether
  /// it did.
  bool tryNow() {
    final now = _now();
    final tried = _triedAt;
    if (!isBackingOffLong ||
        _isTooOften ||
        (tried != null &&
            now.difference(tried).abs() < NetTimings.backoffFirst)) {
      return false;
    }
    _triedAt = now;
    _heldStart = _nextStart;
    _nextStart = now;
    _wake.complete();
    _wake = Completer<void>();
    return true;
  }

  Future<http.Response> send(
    Lane lane,
    Future<http.Response> Function() request, {
    bool Function()? wanted,
  }) {
    final job = _Job(request, wanted);
    final turnedAway = lane != Lane.trickle && isBackingOffLong;
    if (turnedAway && !(lane == Lane.page && tryNow())) {
      log(name, '${lane.name} request turned away, backing off');
      job.done.completeError(const GateBackingOff());
      return job.done.future;
    }
    switch (lane) {
      case Lane.page:
        _page.add(job);
      case Lane.screen:
        _screen.add(job);
      case Lane.trickle:
        _trickle.add(job);
    }
    _run();
    return job.done.future;
  }

  Future<void> _run() async {
    if (_running) return;
    _running = true;
    while (_page.isNotEmpty || _screen.isNotEmpty || _trickle.isNotEmpty) {
      final nextStart = _nextStart;
      if (nextStart != null) {
        final untilNext = _timeUntil(nextStart);
        if (untilNext > Duration.zero) {
          final wake = _wake.future;
          await Future.any([_wait(untilNext), wake]);
          // cut short, or put off meanwhile
          if (_nextStart != nextStart) continue;
        }
      }
      // picked after the wait, so a page or screen request that arrived
      // meanwhile wins
      final job = _next();
      if (job == null) continue;
      _startIn(gap);
      try {
        final response = await _start(job).timeout(timeout);
        // MAL answers 403 when it is asked too often
        if (const {403, 429}.contains(response.statusCode) ||
            response.statusCode >= 500) {
          log(name, 'status ${response.statusCode}');
          _isTooOften = response.statusCode < 500;
          _slowDown();
        } else {
          _backoff.reset();
          _backingOff = false;
          _heldStart = null;
        }
        job.done.complete(response);
      } catch (error, stack) {
        log(name, 'request failed: ${error.runtimeType}');
        _isTooOften = false;
        _slowDown();
        job.done.completeError(error, stack);
      }
    }
    _running = false;
  }

  Future<http.Response> _start(_Job job) {
    if (!_debugBuild) return job.request();
    return switch (trouble) {
      MalTrouble.normal => job.request(),
      MalTrouble.slow => Completer<http.Response>().future,
      MalTrouble.rateLimited => Future.value(http.Response('', 429)),
      MalTrouble.offline => Future.error(
        const SocketException('fake trouble: offline'),
      ),
    };
  }

  _Job? _next() {
    while (_page.isNotEmpty || _screen.isNotEmpty || _trickle.isNotEmpty) {
      // the page's own requests keep their order; on the screen the newest
      // card is the one being looked at
      final job = _page.isNotEmpty
          ? _page.removeFirst()
          : _screen.isNotEmpty
          ? _screen.removeLast()
          : _trickle.removeFirst();
      if (job.wanted?.call() ?? true) return job;
      job.done.completeError(const RequestCancelled());
    }
    return null;
  }

  void _slowDown() {
    _backingOff = true;
    // a try that found the line still down leaves the wait as it was
    final held = _heldStart;
    _heldStart = null;
    final left = held?.difference(_now());
    final wait = left != null && left > gap && !_isTooOften
        ? left
        : _backoff.next();
    _startIn(wait);
    log(name, 'backing off ${wait.inSeconds} s');
    if (!isBackingOffLong) return;
    for (final queue in [_page, _screen]) {
      while (queue.isNotEmpty) {
        queue.removeFirst().done.completeError(const GateBackingOff());
      }
    }
  }

  /// Backing off past the first step, which is short enough to wait out: a
  /// screen's request is turned away and the scan stops.
  bool get isBackingOffLong {
    final nextStart = _nextStart;
    return _backingOff &&
        nextStart != null &&
        _timeUntil(nextStart) > NetTimings.backoffFirst;
  }

  void _startIn(Duration wait) {
    _lastWait = wait;
    _nextStart = _now().add(wait);
  }

  // a clock set back would leave the next start far off: the wait counts
  // from now again then
  Duration _timeUntil(DateTime nextStart) {
    final left = nextStart.difference(_now());
    if (left <= _lastWait) return left;
    _startIn(_lastWait);
    return _lastWait;
  }
}

class _Job {
  _Job(this.request, this.wanted);

  final Future<http.Response> Function() request;
  final bool Function()? wanted;
  final done = Completer<http.Response>();
}
