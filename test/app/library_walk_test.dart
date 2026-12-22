import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/detail/title_entry.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/main.dart';
import 'package:konsou/screens/detail/detail_screen.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_row_list.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:konsou/screens/library/library_top.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/library_rows.dart';
import '../support/library_screen_app.dart' show libraryContainer;
import '../support/pump_widget.dart';

// the whole app over 60 not linked titles, newest first: t0, t1 and on
void main() {
  const window = Size(1280, 800);
  final onWindows = TargetPlatformVariant.only(TargetPlatform.windows);

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    mockWindowBounds(window);
  });

  // fixed frames: a skeleton never lets the page settle
  Future<void> pumpFrames(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  Future<void> pumpApp(WidgetTester tester, LibraryLayout layout) async {
    setWindow(tester, window);
    final router = buildRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          libraryRowsProvider.overrideWith(
            (ref) async => [
              for (var i = 0; i < 60; i++)
                buildRow('t$i', name: 'Title $i', addedAt: 100 - i),
            ],
          ),
          libraryFindMatchesProvider.overrideWith((ref) async => null),
          coverStoreProvider.overrideWithValue(null),
          coverSavedProvider.overrideWith((ref) => const Stream.empty()),
          pageLinkingProvider.overrideWithValue(null),
          for (var i = 0; i < 60; i++)
            notLinkedPageProvider('t$i').overrideWith(
              (ref) async => NotLinkedPage(
                entry: TitleEntry(
                  entryId: 't$i',
                  status: EntryStatus.watching,
                  episodesWatched: 0,
                  finishedWatches: const [],
                  name: 'Title $i',
                ),
                suggestions: const [],
              ),
            ),
        ],
        child: KonsouApp(router: router),
      ),
    );
    await tester.pump(Timings.windowRestoreSettle);
    await tester.pump();
    await libraryContainer(tester)
        .read(libraryLayoutChoiceProvider.notifier)
        .select(layout);
    await pumpFrames(tester);
  }

  Future<void> press(WidgetTester tester, LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await pumpFrames(tester);
  }

  Finder titleOf(String id) => find.byWidgetPredicate(
    (widget) =>
        (widget is LibraryGridCard && widget.row.entryId == id) ||
        (widget is LibraryListRow && widget.row.entryId == id),
  );

  // the title whose own card or row has the keyboard; null while a key inside
  // a row, or anything else, has it
  String? focusedTitle() {
    final context = FocusManager.instance.primaryFocus?.context;
    String? id;
    var pressables = 0;
    context?.visitAncestorElements((element) {
      final widget = element.widget;
      if (widget is Pressable) pressables++;
      if (widget is LibraryGridCard) id = widget.row.entryId;
      if (widget is LibraryListRow) id = widget.row.entryId;
      return id == null;
    });
    return pressables == 1 ? id : null;
  }

  Future<void> focusTitle(WidgetTester tester, String id) async {
    final inside = find
        .descendant(of: titleOf(id), matching: find.byType(GestureDetector))
        .first;
    Focus.of(tester.element(inside)).requestFocus();
    await pumpFrames(tester);
    expect(focusedTitle(), id);
  }

  // the rows scroll under the page's top, which must not hide the one in use
  void expectClearOfTop(WidgetTester tester, String id) => expect(
    tester.getTopLeft(titleOf(id)).dy,
    greaterThanOrEqualTo(tester.getBottomLeft(find.byType(LibraryTop)).dy),
    reason: '$id is under the top',
  );

  ScrollPosition position(WidgetTester tester) => tester
      .state<ScrollableState>(
        find
            .descendant(
              of: find.byType(LibraryRowList),
              matching: find.byType(Scrollable),
            )
            .first,
      )
      .position;

  testWidgets('arrows move across the cards, up and down by a grid row', (
    tester,
  ) async {
    await pumpApp(tester, LibraryLayout.grid);
    // how many go across, read off the first row
    final top = tester.getTopLeft(titleOf('t0')).dy;
    var across = 1;
    while (tester.getTopLeft(titleOf('t$across')).dy == top) {
      across++;
    }
    expect(across, greaterThan(2));

    await focusTitle(tester, 't1');
    await press(tester, LogicalKeyboardKey.arrowRight);
    expect(focusedTitle(), 't2');
    await press(tester, LogicalKeyboardKey.arrowLeft);
    expect(focusedTitle(), 't1');
    // on past the foot of the window, and back
    for (var row = 1; row <= 4; row++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusedTitle(), 't${1 + row * across}');
    }
    expect(position(tester).pixels, greaterThan(0));
    for (var row = 3; row >= 0; row--) {
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(focusedTitle(), 't${1 + row * across}');
      expectClearOfTop(tester, 't${1 + row * across}');
    }
  }, variant: onWindows);

  testWidgets('arrows move down and up the list a row at a time', (
    tester,
  ) async {
    await pumpApp(tester, LibraryLayout.list);
    await focusTitle(tester, 't0');
    for (var i = 1; i <= 20; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
      expect(focusedTitle(), 't$i');
    }
    expect(position(tester).pixels, greaterThan(0));
    for (var i = 19; i >= 0; i--) {
      await press(tester, LogicalKeyboardKey.arrowUp);
      expect(focusedTitle(), 't$i');
      expectClearOfTop(tester, 't$i');
    }
  }, variant: onWindows);

  testWidgets('arrows keep clear of the top under a Name sort too', (
    tester,
  ) async {
    await pumpApp(tester, LibraryLayout.list);
    await libraryContainer(tester)
        .read(librarySortChoiceProvider.notifier)
        .pickSort(SortBy.name);
    await pumpFrames(tester);
    await focusTitle(tester, 't0');
    for (var i = 0; i < 20; i++) {
      await press(tester, LogicalKeyboardKey.arrowDown);
    }
    expect(position(tester).pixels, greaterThan(0));
    for (var i = 0; i < 20; i++) {
      await press(tester, LogicalKeyboardKey.arrowUp);
      expectClearOfTop(tester, focusedTitle()!);
    }
    expect(focusedTitle(), 't0');
  }, variant: onWindows);

  for (final layout in LibraryLayout.values) {
    testWidgets('Enter opens the title the arrows reached, ${layout.name}', (
      tester,
    ) async {
      await pumpApp(tester, layout);
      await focusTitle(tester, 't0');
      await press(tester, LogicalKeyboardKey.arrowDown);
      final reached = focusedTitle();
      expect(reached, isNotNull);
      expect(reached, isNot('t0'));
      await press(tester, LogicalKeyboardKey.enter);
      final detail = tester.widget<DetailScreen>(find.byType(DetailScreen));
      expect(detail.entryId, reached);
    }, variant: onWindows);

    testWidgets('Back finds the ${layout.name} where it was scrolled to', (
      tester,
    ) async {
      await pumpApp(tester, layout);
      position(tester).jumpTo(700);
      await pumpFrames(tester);
      await tester.tapAt(const Offset(500, 500));
      await pumpFrames(tester);
      expect(find.byType(DetailScreen), findsOneWidget);
      expect(find.byType(LibraryScreen), findsNothing);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.altLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.altLeft);
      await pumpFrames(tester);
      expect(find.byType(DetailScreen), findsNothing);
      expect(position(tester).pixels, 700);
    }, variant: onWindows);
  }
}
