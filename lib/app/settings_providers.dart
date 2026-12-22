import 'dart:async';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/local_copies.dart';
import '../net/log.dart';
import 'providers.dart';

export '../data/local_copies.dart' show LocalCopy;
export '../detail/streamer_mode.dart' show streamerModeKey;
export '../library/entry_edits.dart' show autoMarkEarlierKey;

part 'settings_providers.g.dart';

/// A setting that is on or off, kept in the record under [key]. Off until it
/// is read, and when it was never set.
@riverpod
class SwitchSetting extends _$SwitchSetting {
  @override
  bool build(String key) {
    unawaited(_read());
    return false;
  }

  Future<void> _read() async {
    final saved = await ref
        .read(servicesProvider)
        .databases
        .record
        .readSetting(key);
    // a press while it was read has the last word
    if (ref.mounted && !_pressed) state = saved == 'true';
  }

  var _pressed = false;

  /// Shows [on] at once and saves it; goes back when it cannot be saved.
  Future<void> set({required bool on}) async {
    final before = state;
    _pressed = true;
    state = on;
    try {
      await ref
          .read(servicesProvider)
          .databases
          .record
          .writeSetting(key, '$on', DateTime.now().millisecondsSinceEpoch);
    } catch (error, stack) {
      logError('settings', 'a switch was not saved', error, stack);
      if (ref.mounted) state = before;
    }
  }
}

/// Whether this system has a window for saving a file.
@riverpod
bool canSaveFiles(Ref ref) =>
    ref.watch(servicesProvider).fileWindows?.save != null;

/// The saved copies of the record, newest first.
@riverpod
Future<List<LocalCopy>> localCopies(Ref ref) =>
    listLocalCopies(ref.watch(servicesProvider).dataFolder);

/// How many bytes of covers and pictures are kept, null when this build
/// keeps none.
@riverpod
Future<int?> coversSize(Ref ref) async =>
    ref.watch(coverStoreProvider)?.readSize();

/// Deletes every kept cover and picture.
@riverpod
Future<void> Function() clearCovers(Ref ref) => () async {
  await ref.read(coverStoreProvider)?.clear();
  if (!ref.mounted) return;
  ref
    ..invalidate(keptCoversProvider)
    ..invalidate(coverFileProvider)
    ..invalidate(coversSizeProvider);
};

/// The app's version, "1.0.0".
@riverpod
Future<String> appVersion(Ref ref) async =>
    (await PackageInfo.fromPlatform()).version;

/// Reads what this run has logged, null when there is no log.
@riverpod
Future<String?> Function() logReader(Ref ref) => readLog;
