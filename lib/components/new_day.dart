import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';

import '../design/timings.dart';

/// Tells a page left open that the day has changed, so it does not go on
/// showing yesterday's.
mixin NewDay<T extends StatefulWidget> on State<T> {
  late final Timer _watch;
  var _day = _today();

  static DateTime _today() => _dayOf(clock.now());

  static DateTime _dayOf(DateTime time) =>
      DateTime(time.year, time.month, time.day);

  /// Called within half a minute of the change, or of the app coming back.
  void onNewDay();

  @override
  void initState() {
    super.initState();
    _watch = Timer.periodic(Timings.agoRefresh, (_) {
      final today = _today();
      if (today == _day) return;
      _day = today;
      onNewDay();
    });
  }

  @override
  void dispose() {
    _watch.cancel();
    super.dispose();
  }
}
