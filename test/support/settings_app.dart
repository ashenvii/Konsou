import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/list_files.dart';
import 'package:konsou/app/settings_providers.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/app/update_providers.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/screens/settings/settings_screen.dart';

import 'pump_widget.dart';

/// Sync's account standing still at [shown], noting what was asked of it.
class FakeSyncAccount extends SyncAccount {
  FakeSyncAccount(this.shown, this.calls);

  final SyncAccountState? shown;
  final List<String> calls;

  @override
  SyncAccountState? build() => shown;

  @override
  Future<void> signIn() async => calls.add('sign in');

  @override
  Future<void> signOut() async => calls.add('sign out');

  @override
  Future<void> syncNow() async => calls.add('sync');
}

/// The list's files standing still at [shown], noting what was asked of them.
class FakeListFiles extends ListFiles {
  FakeListFiles(this.shown, this.calls);

  final ListFilesState shown;
  final List<String> calls;

  @override
  ListFilesState build() => shown;

  @override
  Future<void> choose() async => calls.add('choose');

  @override
  Future<void> add() async => calls.add('add');

  @override
  Future<void> goBackTo(LocalCopy copy) async =>
      calls.add('go back to ${copy.titles}');

  @override
  Future<void> deleteLibrary({required bool everywhere}) async =>
      calls.add(everywhere ? 'delete everywhere' : 'delete here');
}

/// A switch kept in memory.
class FakeSwitch extends SwitchSetting {
  FakeSwitch({this.on = false});

  final bool? on;

  @override
  bool? build(String key) => on;

  @override
  Future<void> set({required bool on}) async => state = on;
}

/// The title names kept in memory.
class FakeTitleNames extends TitleNames {
  @override
  TitleLanguage build() => TitleLanguage.romaji;

  @override
  Future<void> pick(TitleLanguage language) async => state = language;
}

/// Updates standing still at [shown], noting what was asked of them.
class FakeAppUpdate extends AppUpdate {
  FakeAppUpdate(this.shown, this.calls);

  final UpdateStatus? shown;
  final List<String> calls;

  @override
  UpdateStatus? build() => shown;

  @override
  Future<void> check() async => calls.add('check for updates');

  @override
  Future<void> restart() async => calls.add('restart');
}

const noFiles = (job: null, chosen: null, saved: null);

/// What the Settings page reads, standing still. [calls] notes what its keys
/// asked for.
List<Override> buildSettingsOverrides({
  required List<String> calls,
  required SyncAccountState? sync,
  required ListFilesState files,
  required List<LocalCopy> copies,
  required int? covers,
  required int titles,
  required bool canSave,
  required bool? streamer,
  required UpdateStatus? update,
  FakeSyncAccount Function(List<String> calls)? account,
}) {
  return [
    appUpdateProvider.overrideWith(() => FakeAppUpdate(update, calls)),
    syncAccountProvider.overrideWith(
      () => account?.call(calls) ?? FakeSyncAccount(sync, calls),
    ),
    listFilesProvider.overrideWith(() => FakeListFiles(files, calls)),
    localCopiesProvider.overrideWith((ref) async => copies),
    coversSizeProvider.overrideWith((ref) async => covers),
    titleCountProvider.overrideWith((ref) => Stream.value(titles)),
    titleNamesProvider.overrideWith(FakeTitleNames.new),
    appVersionProvider.overrideWith((ref) async => '1.0.0'),
    canSaveFilesProvider.overrideWithValue(canSave),
    switchSettingProvider(autoMarkEarlierKey).overrideWith(FakeSwitch.new),
    switchSettingProvider(streamerModeKey)
        .overrideWith(() => FakeSwitch(on: streamer)),
  ];
}

/// The Settings page alone in a window of [size], over what it is given.
/// [touch] makes it a phone's, and [startAt] is the part asked for. Returns
/// what its keys asked for, and the page's key for a picture.
Future<({List<String> calls, GlobalKey shot})> pumpSettings(
  WidgetTester tester, {
  required Size size,
  SyncAccountState? sync,
  ListFilesState files = noFiles,
  List<LocalCopy> copies = const [],
  int? covers = 155189248,
  int titles = 1241,
  bool canSave = true,
  bool? streamer = false,
  UpdateStatus? update,
  double textScale = 1,
  bool lessMotion = false,
  bool touch = false,
  String? startAt,
}) async {
  if (touch) {
    TouchTarget.debugForce = true;
    addTearDown(() => TouchTarget.debugForce = null);
  }
  setWindow(tester, size);
  final calls = <String>[];
  final shot = GlobalKey();
  final overrides = buildSettingsOverrides(
    calls: calls,
    sync: sync,
    files: files,
    copies: copies,
    covers: covers,
    titles: titles,
    canSave: canSave,
    streamer: streamer,
    update: update,
  );
  await tester.pumpWidget(
    RepaintBoundary(
      key: shot,
      child: ProviderScope(
        overrides: overrides,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              disableAnimations: lessMotion,
              size: size,
              textScaler: TextScaler.linear(textScale),
            ),
            child: DefaultTextStyle(
              style: const TextStyle(fontFamily: Tokens.sans),
              // read as it is built, so a change of colors reaches it
              child: Builder(
                builder: (_) => ColoredBox(
                  color: Tokens.ground,
                  child: TapRegionSurface(
                    child: Overlay(
                      initialEntries: [
                        OverlayEntry(
                          builder: (_) => SettingsScreen(startAt: startAt),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return (calls: calls, shot: shot);
}
