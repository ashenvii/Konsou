import 'dart:async';

import 'package:flutter/widgets.dart';

import '../net/log.dart';

/// Logs the window's size, pixel ratio and text scale after the first frame
/// and again whenever one changes and settles, so a layout bug can be matched
/// to the size it happened at.
class WindowLog with WidgetsBindingObserver {
  /// The pause after the last resize event before the size is logged.
  static const Duration settle = Duration(milliseconds: 400);

  Timer? _timer;
  String? _last;

  /// Starts watching. The first line is written after the first frame.
  void start() {
    WidgetsBinding.instance.addObserver(this);
    WidgetsBinding.instance.addPostFrameCallback((_) => _write());
  }

  /// Stops watching.
  void stop() {
    _timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
  }

  @override
  void didChangeMetrics() {
    _timer?.cancel();
    _timer = Timer(settle, _write);
  }

  @override
  void didChangeTextScaleFactor() => didChangeMetrics();

  void _write() {
    final dispatcher = WidgetsBinding.instance.platformDispatcher;
    final view = dispatcher.views.firstOrNull;
    if (view == null) return;
    final size = view.physicalSize / view.devicePixelRatio;
    final text =
        '${size.width.round()} x ${size.height.round()} at '
        '${view.devicePixelRatio}x, text ${dispatcher.textScaleFactor}x';
    if (text == _last) return;
    _last = text;
    log('window', text);
  }
}
