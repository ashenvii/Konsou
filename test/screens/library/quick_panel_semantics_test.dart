import 'dart:async';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/shortcuts.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/semantics_spy.dart';
import '../../support/semantics_tree.dart';

LibraryRow row(
  String id,
  String status, {
  String? name,
  int addedAt = 0,
  int? score,
  int seasons = 1,
  bool scorePending = false,
  String type = 'tv',
  String startDate = '2023-01-01',
}) => LibraryRow(
  current: LibraryEntry(
    entryId: id,
    name: name ?? 'Title $id',
    status: EntryStatus.parse(status),
    episodesWatched: 2,
    addedAt: addedAt,
    changedAt: addedAt,
    score: score,
    malId: 1,
    hasDetails: true,
    episodes: 12,
    mediaType: type,
    startDate: startDate,
    scorePending: scorePending,
  ),
  entryIds: [for (var i = 0; i < seasons; i++) seasons == 1 ? id : '$id-$i'],
  addedAt: addedAt,
  changedAt: addedAt,
);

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

void main() {
  SemanticsSpyBinding();
  late FakeEdits edits;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    edits = FakeEdits();
    orphans.clear();
  });

  Future<void> pumpScreen(WidgetTester tester, List<LibraryRow> rows) async {
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRowsProvider.overrideWith((ref) => Future.value(rows)),
          libraryFindMatchesProvider.overrideWith((ref) async => null),
          entryActionsProvider.overrideWith(
            (ref) => edits..reload = () => ref.invalidate(libraryRowsProvider),
          ),
          coverSavedProvider.overrideWith((ref) => const Stream.empty()),
        ],
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: const MediaQueryData(size: Size(1100, 800)),
            child: AppShortcuts(
              libraryOpen: false,
              child: TapRegionSurface(
                child: Overlay(
                  initialEntries: [
                    OverlayEntry(
                      builder: (context) => LibraryScreen(onOpen: (_) {}),
                    ),
                  ],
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

  // The Windows accessibility bridge refuses an update that sends a node its
  // tree cannot reach (the probe logged one such error per frame while a
  // modal blocked the page), and a screen reader is left with a stale tree.
  testWidgets('opening and closing the quick panel sends no node without a '
      'parent', (tester) async {
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, [
      for (var i = 0; i < 12; i++) row('$i', 'watching', name: 'Title $i'),
    ]);
    spyStep = 'open';
    await tester.tap(find.text('Title 0'), buttons: kSecondaryButton);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // the panel's own keys are in the tree the screen reader walks, and the
    // rows behind it are not
    expect(nodesLabelled(tester, 'Open details'), 1);
    expect(nodesLabelled(tester, 'Title 5'), 0);
    spyStep = 'close';
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    // the page is back once the panel has gone
    expect(nodesLabelled(tester, 'Title 5'), greaterThan(0));
    expect(nodesLabelled(tester, 'Open details'), 0);
    handle.dispose();
    expect(orphans, isEmpty);
  });

  // The panel is an entry of the overlay of its own, so the dim is not under
  // the row: a press on the page behind it closes the panel and nothing else.
  testWidgets('a press on the dim closes the panel and edits nothing', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, [
      for (var i = 0; i < 12; i++) row('$i', 'watching', name: 'Title $i'),
    ]);
    spyStep = 'open';
    await tester.tap(find.text('Title 0'), buttons: kSecondaryButton);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(nodesLabelled(tester, 'Open details'), 1);
    spyStep = 'press';
    await tester.tapAt(const Offset(900, 600));
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(nodesLabelled(tester, 'Open details'), 0);
    expect(edits.calls, isEmpty);
    handle.dispose();
    expect(orphans, isEmpty);
  });

  // The panel is shown again at once, and goes quietly if the page is torn
  // down with it open.
  testWidgets('opening it twice in a row and leaving it open is clean', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpScreen(tester, [
      for (var i = 0; i < 12; i++) row('$i', 'watching', name: 'Title $i'),
    ]);
    for (var n = 0; n < 2; n++) {
      spyStep = 'open $n';
      await tester.tap(find.text('Title $n'), buttons: kSecondaryButton);
      await tester.pump(const Duration(milliseconds: 16));
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.tap(find.text('Title 3'), buttons: kSecondaryButton);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await tester.pumpWidget(const SizedBox());
    handle.dispose();
    expect(tester.takeException(), isNull);
    expect(orphans, isEmpty);
  });
}
