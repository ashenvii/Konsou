import 'dart:async';

import 'package:package_info_plus/package_info_plus.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/edit_clock.dart';
import '../data/local_copies.dart';
import '../library/load_library.dart';
import '../library/title_language.dart';
import '../net/log.dart';
import 'detail_providers.dart';
import 'library_providers.dart';
import 'providers.dart';
import 'quick_search_providers.dart';

export '../data/local_copies.dart' show CopyChanges, ListChange, LocalCopy;
export '../detail/streamer_mode.dart' show streamerModeKey;
export '../library/entry_edits.dart' show autoMarkEarlierKey;
export '../library/title_language.dart' show TitleLanguage;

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

/// Which title name every page shows, Romaji until it is read.
@riverpod
class TitleNames extends _$TitleNames {
  @override
  TitleLanguage build() {
    unawaited(_read());
    return TitleLanguage.romaji;
  }

  var _picks = 0;

  Future<void> _read() async {
    final saved = await readTitleLanguage(
      ref.read(servicesProvider).databases.record,
    );
    // a pick while it was read has the last word
    if (ref.mounted && _picks == 0) state = saved;
  }

  /// Shows [language] as picked at once and saves it for every device; goes
  /// back when it cannot be saved.
  Future<void> pick(TitleLanguage language) async {
    if (language == state) return;
    final before = state;
    final pick = ++_picks;
    state = language;
    final services = ref.read(servicesProvider);
    final record = services.databases.record;
    try {
      await record.writeSetting(
        titleLanguageKey,
        language.stored,
        await readEditTime(record, DateTime.now()),
      );
    } catch (error, stack) {
      logError('settings', 'the title names were not saved', error, stack);
      if (ref.mounted && pick == _picks) state = before;
      return;
    }
    services.sync?.noteChange();
    if (!ref.mounted) return;
    ref
      ..invalidate(libraryRowsProvider)
      ..invalidate(detailPageProvider)
      ..invalidate(watchOrderProvider)
      ..invalidate(recommendedTitlesProvider)
      ..invalidate(notLinkedPageProvider);
    await ref.read(quickSearchProvider.notifier).readAgain();
  }
}

/// How many titles are on the list, as it changes.
@riverpod
Stream<int> titleCount(Ref ref) {
  final record = ref.watch(servicesProvider).databases.record;
  return record
      .customSelect('SELECT count(*) FROM entry', readsFrom: {record.entry})
      .map((row) => row.read<int>('count(*)'))
      .watchSingle();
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

/// A request for the keyboard in Settings' search, as Ctrl F makes; the count
/// makes a repeat fire.
@Riverpod(keepAlive: true)
class SettingsFindRequest extends _$SettingsFindRequest {
  @override
  int build() => 0;

  void open() => state++;
}

/// A request for the Sync part of Settings, as the cloud in the title bar
/// makes; the count makes a repeat fire.
@Riverpod(keepAlive: true)
class SettingsSyncRequest extends _$SettingsSyncRequest {
  @override
  int build() => 0;

  void open() => state++;
}
