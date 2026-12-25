import 'package:flutter/scheduler.dart';

import '../../components/countdown.dart';
import 'nekomimi_puppet.dart';

/// One step of an act, [time] milliseconds long: a wait, or with [move] a
/// motion that is told its share from 0 to 1 on every frame.
class Beat {
  const Beat(this.time, {this.move});

  /// Waits until [StagePlayer.skipPark].
  static const park = Beat(double.infinity);

  final double time;
  final void Function(double share)? move;
}

/// Something that happens at its own moment while an act goes on.
class StageCue {
  StageCue._(this._at, this._run);

  final double _at;
  final void Function() _run;
}

/// Plays one act at a time on a [StageClock], from one ticker. An act is a
/// list of [Beat]s made as it goes, so starting another just drops the old
/// one. The ticker runs only while something moves; a longer wait is a timer.
class StagePlayer {
  StagePlayer(TickerProvider vsync, this._clock) {
    _ticker = vsync.createTicker(_tick);
  }

  final StageClock _clock;
  late final Ticker _ticker;
  late final _sleep = Countdown(onDone: _wake);
  Duration _ticked = Duration.zero;
  double _sleptFrom = 0;

  Iterator<Beat>? _act;
  Beat? _beat;
  double _began = 0;
  final List<StageCue> _cues = [];
  bool _held = false;

  // a wait this short is not worth stopping the ticker for
  static const _nap = 100.0;

  /// Nothing goes on while held, and it all goes on from there after.
  set held(bool held) {
    if (held == _held) return;
    if (held) {
      _setClock();
      _sleep.cancel();
      _ticker.stop();
    }
    _held = held;
    _run();
  }

  void play(Iterable<Beat> act) => change(() {
    _cues.clear();
    _act = act.iterator;
    _step();
  });

  /// Makes a change on the stage outside of an act.
  void change(void Function() make) {
    _setClock();
    make();
    _clock.tick();
    _run();
  }

  StageCue cue(double wait, void Function() run) {
    final cue = StageCue._(_clock.now + wait, run);
    _cues.add(cue);
    return cue;
  }

  void dropCue(StageCue? cue) => _cues.remove(cue);

  void skipPark() {
    if (_beat?.time == double.infinity) change(_step);
  }

  void dispose() {
    _sleep.dispose();
    _ticker.dispose();
  }

  void _step() {
    final act = _act;
    _began = _clock.now;
    _beat = null;
    if (act == null) return;
    final more = act.moveNext();
    // the act may have started another one
    if (!identical(act, _act)) return;
    if (more) {
      _beat = act.current;
    } else {
      _act = null;
    }
  }

  double get _beatEnd => switch (_beat) {
    null => double.infinity,
    final beat => _began + beat.time,
  };

  StageCue? get _nextCue {
    StageCue? next;
    for (final cue in _cues) {
      if (next == null || cue._at < next._at) next = cue;
    }
    return next;
  }

  double get _due {
    final cue = _nextCue;
    return cue != null && cue._at < _beatEnd ? cue._at : _beatEnd;
  }

  // every beat and cue runs at its own time, so a slow frame loses nothing
  void _advance(double to) {
    for (var due = _due; due <= to; due = _due) {
      _clock.now = due;
      final cue = _nextCue;
      if (cue != null && cue._at <= due) {
        _cues.remove(cue);
        cue._run();
      } else {
        _beat!.move?.call(1);
        _step();
      }
    }
    _clock.now = to;
    if (_beat case Beat(:final time, :final move?)) {
      move((to - _began) / time);
    }
  }

  void _tick(Duration elapsed) {
    final step = elapsed - _ticked;
    _ticked = elapsed;
    _advance(_clock.now + step.inMicroseconds / 1000);
    _clock.tick();
    _run();
  }

  void _wake() {
    _advance(_sleptFrom + _sleep.total.inMicroseconds / 1000);
    _clock.tick();
    _run();
  }

  // the clock stands still in a sleep, so it is put right first
  void _setClock() {
    if (!_sleep.running) return;
    final slept = _sleep.total - _sleep.left;
    _clock.now = _sleptFrom + slept.inMicroseconds / 1000;
    _sleptFrom = _clock.now;
  }

  void _run() {
    if (_held) return;
    final wait = _due - _clock.now;
    final moving = _clock.now < _clock.movingUntil || _beat?.move != null;
    if (moving || wait < _nap) {
      _sleep.cancel();
      if (_ticker.isActive) return;
      _ticked = Duration.zero;
      _ticker.start();
      return;
    }
    _ticker.stop();
    if (wait == double.infinity) return _sleep.cancel();
    _sleptFrom = _clock.now;
    _sleep.start(Duration(microseconds: (wait * 1000).ceil()));
  }
}
