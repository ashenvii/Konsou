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
import 'package:konsou/library/library_view.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
  late FakeEdits edits;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    edits = FakeEdits();
  });

  Future<void> pumpScreen(WidgetTester tester, List<LibraryRow> rows) async {
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    // a route builds its page once and the overlay hands back the same
    // widget, so an entry added over it (the quick panel's) rebuilds nothing
    // under it; the entry here does the same
    final screen = LibraryScreen(onOpen: (_) {});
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
                  initialEntries: [OverlayEntry(builder: (context) => screen)],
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

  bool isRow(Widget widget) =>
      widget is LibraryListRow || widget is LibraryGridCard;

  // The probe showed every visible row built again in the first frame of the
  // quick panel opening and closing (22 rows, up to 18 ms of layout), though
  // no row had changed.
  for (final layout in LibraryLayout.values) {
    testWidgets('opening and closing the quick panel does not build the other '
        'rows again, in $layout', (tester) async {
      await pumpScreen(tester, [
        for (var i = 0; i < 12; i++) row('$i', 'watching', name: 'Title $i'),
      ]);
      final container = ProviderScope.containerOf(
        tester.element(find.byType(LibraryScreen)),
      );
      await container.read(libraryLayoutChoiceProvider.notifier).select(layout);
      await tester.pump();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      var rebuilt = 0;
      debugOnRebuildDirtyWidget = (element, builtOnce) {
        if (isRow(element.widget)) rebuilt++;
      };
      addTearDown(() => debugOnRebuildDirtyWidget = null);
      final shown = find.byWidgetPredicate(isRow).evaluate().length;
      expect(shown, greaterThan(5), reason: 'the rows are on screen');

      await tester.tap(find.text('Title 0'), buttons: kSecondaryButton);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final opening = rebuilt;
      rebuilt = 0;
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      final closing = rebuilt;
      // the row the panel belongs to may build again; the others never do
      expect(opening, lessThan(shown ~/ 2));
      expect(closing, lessThan(shown ~/ 2));
    });
  }
}
