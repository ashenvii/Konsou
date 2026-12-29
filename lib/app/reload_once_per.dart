import 'package:flutter/foundation.dart' show VoidCallback;
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../components/countdown.dart';

/// Runs [reload] a [gap] after the first of [changes], and once for all that
/// come in it, for as long as [ref]'s provider lives.
void reloadOncePer(
  Ref ref,
  Duration gap,
  Stream<void> changes,
  VoidCallback reload,
) {
  final wait = Countdown(onDone: reload);
  final listener = changes.listen((_) {
    if (!wait.running) wait.start(gap);
  });
  ref.onDispose(() {
    wait.dispose();
    listener.cancel();
  });
}
