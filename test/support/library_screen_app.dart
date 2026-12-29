import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/shortcuts.dart';
import 'package:konsou/app/sync_account.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/library_screen.dart';

import 'library_rows.dart';
import 'pump_widget.dart';
import 'render_png.dart';

/// A row as the Library screen tests use it: entry [id] at [status], 2 of 12
/// episodes watched, linked and with details. [seasons] above 1 makes a
/// series row whose entries are `id-0`, `id-1` and on.
LibraryRow listedRow(
  String id,
  String status, {
  String? name,
  int addedAt = 0,
  int? score,
  int seasons = 1,
  bool scorePending = false,
  String type = 'tv',
  String startDate = '2023-01-01',
}) => buildRow(
  id,
  name: name ?? 'Title $id',
  status: EntryStatus.parse(status),
  episodesWatched: 2,
  addedAt: addedAt,
  score: score,
  malId: 1,
  hasDetails: true,
  episodes: 12,
  mediaType: type,
  startDate: startDate,
  scorePending: scorePending,
  entryIds: [for (var i = 0; i < seasons; i++) seasons == 1 ? id : '$id-$i'],
);

/// What every Library screen test overrides: [edits] as the entry actions,
/// reloading the rows after each edit, and no covers saving.
List<Override> screenOverrides(FakeEdits edits) => [
  entryActionsProvider.overrideWith(
    (ref) => edits..reload = () => ref.invalidate(libraryRowsProvider),
  ),
  coverSavedProvider.overrideWith((ref) => const Stream.empty()),
  syncAccountProvider.overrideWithValue(null),
];

/// The Library screen in a 1100 by 800 window over [rows], with [edits] as
/// its entry actions, first fades done. [screen] stands in for a plain one.
Future<void> pumpLibraryScreen(
  WidgetTester tester,
  List<LibraryRow> rows,
  FakeEdits edits, {
  Widget? screen,
  Stream<Set<String>> news = const Stream.empty(),
}) async {
  tester.view.physicalSize = const Size(1100, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  // a route builds its page once and the overlay hands back the same
  // widget, so an entry added over it (the quick panel's) rebuilds nothing
  // under it; the entry here does the same
  final shown = screen ?? LibraryScreen(onOpen: (_) {});
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryRowsProvider.overrideWith((ref) => Future.value(rows)),
        libraryFindMatchesProvider.overrideWith((ref) async => null),
        syncedNewsProvider.overrideWith((ref) => news),
        ...screenOverrides(edits),
      ],
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(1100, 800)),
          child: AppShortcuts(
            libraryOpen: false,
            child: TapRegionSurface(
              child: Overlay(
                initialEntries: [OverlayEntry(builder: (context) => shown)],
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  await tester.pump(Tokens.motionFirstFade);
  await tester.pump(Tokens.motionFirstFade);
}

/// The Library screen over [rows] (loading while they never come) in a
/// window of [size], on the ground, for render files. Returns the key to
/// capture.
Future<GlobalKey> pumpLibraryShot(
  WidgetTester tester, {
  required Future<List<LibraryRow>> rows,
  Size size = const Size(1100, 700),
  double textScale = 1,
}) async {
  await loadAppFonts();
  setWindow(tester, size);
  final key = GlobalKey();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        libraryRowsProvider.overrideWith((ref) => rows),
        coverStoreProvider.overrideWithValue(null),
        syncAccountProvider.overrideWithValue(null),
        coverSavedProvider.overrideWith((ref) => const Stream.empty()),
      ],
      child: shotFrame(
        key,
        MediaQuery(
          data: MediaQueryData(
            size: size,
            textScaler: TextScaler.linear(textScale),
          ),
          child: ColoredBox(
            color: Tokens.ground,
            child: Overlay(
              initialEntries: [
                OverlayEntry(builder: (_) => LibraryScreen(onOpen: (_) {})),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return key;
}

/// Entry actions that note each call in [calls] and reload as the real ones
/// do.
class FakeEdits implements EntryActions {
  final calls = <String>[];

  // the real actions reload the rows after every edit
  void Function()? reload;

  void _did(String call) {
    calls.add(call);
    reload?.call();
  }

  @override
  Future<EditResult> setStatus(String entryId, EntryStatus target) async {
    _did('status $entryId ${target.name}');
    return EditResult.done;
  }

  @override
  Future<EditResult> addEpisode(String entryId) async {
    _did('episode $entryId');
    return EditResult.done;
  }

  @override
  Future<EditResult> stepEpisodes(String entryId, int by) async {
    _did(by > 0 ? 'episode $entryId' : 'episode less $entryId');
    return EditResult.done;
  }

  @override
  Future<EditResult> setEpisodes(String entryId, int count) async {
    _did('episodes $entryId $count');
    return EditResult.done;
  }

  @override
  Future<void> rate(
    String entryId,
    int? score, {
    bool quietFailure = false,
  }) async => _did('rate $entryId $score');

  @override
  Future<void> undoFinish(String entryId) async => _did('undo finish $entryId');

  @override
  Future<EditResult> uncheck(String entryId) async {
    _did('uncheck $entryId');
    return EditResult.done;
  }

  @override
  Future<EditResult> rewatch(String entryId) async {
    _did('rewatch $entryId');
    return EditResult.done;
  }

  @override
  Future<void> remove(List<String> entryIds) async {
    _did('remove ${entryIds.join(',')}');
  }

  @override
  Future<void> removeWithUndo(List<String> entryIds) async {
    _did('remove later ${entryIds.join(',')}');
  }

  @override
  Future<EditResult> removeEpisode(String entryId) async {
    _did('episode less $entryId');
    return EditResult.done;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

/// The provider container of the Library screen on show.
ProviderContainer libraryContainer(WidgetTester tester) =>
    ProviderScope.containerOf(tester.element(find.byType(LibraryScreen)));
