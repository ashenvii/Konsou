import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/widgets.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../design/tokens.dart';
import 'appearance_setting.dart';
import 'redraw_everything.dart';
import 'system_colors.dart';

export 'appearance_setting.dart';

part 'appearance_choice.g.dart';

/// What was saved on this device, read by `main` before anything is drawn.
@Riverpod(keepAlive: true)
AppearanceSetting savedAppearance(Ref ref) => const AppearanceSetting();

/// The colors the app is in, and the one place that changes them: at a press,
/// at an hour, or with the device.
@Riverpod(keepAlive: true)
class AppearanceChoice extends _$AppearanceChoice {
  Timer? _next;

  @override
  AppearanceSetting build() {
    final watch = _DeviceWatch(refresh);
    WidgetsBinding.instance.addObserver(watch);
    ref.onDispose(() {
      WidgetsBinding.instance.removeObserver(watch);
      _next?.cancel();
    });
    return ref.watch(savedAppearanceProvider);
  }

  /// Whether the device itself is set to light.
  static bool get deviceIsLight =>
      WidgetsBinding.instance.platformDispatcher.platformBrightness ==
      Brightness.light;

  Future<void> pick(Appearance picked) => _set(state.copyWith(picked: picked));

  Future<void> goBy(AutoBy autoBy) => _set(state.copyWith(autoBy: autoBy));

  /// Moves the hour White starts at. It passes over the hour Dark starts at,
  /// or one of the two would never come.
  Future<void> moveWhite(int by) => _set(
    state.copyWith(whiteFrom: _move(state.whiteFrom, by, state.darkFrom)),
  );

  /// Moves the hour Dark starts at, past White's.
  Future<void> moveDark(int by) => _set(
    state.copyWith(darkFrom: _move(state.darkFrom, by, state.whiteFrom)),
  );

  static int _move(int hour, int by, int other) {
    final next = (hour + by) % 24;
    return next == other ? (next + by.sign) % 24 : next;
  }

  Future<void> _set(AppearanceSetting setting) async {
    state = setting;
    refresh();
    await saveAppearance(setting);
  }

  /// Puts the app in the colors it should have now, and waits for the next
  /// change.
  void refresh() {
    final now = clock.now();
    _next?.cancel();
    if (state.nextChange(now) case final next?) {
      _next = Timer(next.difference(now), refresh);
    }
    final palette = state.paletteAt(now, deviceIsLight: deviceIsLight);
    if (palette != Tokens.palette) {
      Tokens.palette = palette;
      redrawEverything();
    }
    unawaited(tintSystem(asDevice: state.goesByDevice));
  }
}

// a timer stands still while the device sleeps, so the hour is looked at again
// as the app comes back
class _DeviceWatch with WidgetsBindingObserver {
  _DeviceWatch(this.onChange);

  final VoidCallback onChange;

  @override
  void didChangePlatformBrightness() => onChange();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) onChange();
  }
}
