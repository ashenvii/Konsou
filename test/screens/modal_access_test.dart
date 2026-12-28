import 'package:flutter/gestures.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/components/app_sheet.dart';
import 'package:konsou/components/pressable.dart';
import 'package:konsou/components/star_rating.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/screens/detail/entry_more_key.dart';
import 'package:konsou/screens/detail/your_entry_sheet.dart';
import 'package:konsou/screens/library/library_grid_card.dart';
import 'package:konsou/screens/library/library_row_menu.dart';
import 'package:konsou/screens/library/quick_panel.dart';

import '../support/detail_app.dart';
import '../support/library_screen_app.dart';
import '../support/pump_widget.dart';
import '../support/semantics_spy.dart';
import '../support/semantics_tree.dart';

/// The quick panel and the Your entry sheet for a keyboard and a screen
/// reader, in the whole app with its routes: a page inside a route holds the
/// focus already, which a screen pumped alone does not show.
void main() {
  SemanticsSpyBinding();
  late FakeEdits edits;

  setUp(() => edits = resetSpiedApp());

  // 40 frames of 16 ms, long enough for a panel to come or go
  Future<void> runFrames(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
  }

  void setAccess(
    WidgetTester tester, {
    double textScale = 1,
    bool still = false,
  }) {
    setWindow(tester, const Size(1200, 800));
    tester.platformDispatcher
      ..textScaleFactorTestValue = textScale
      ..accessibilityFeaturesTestValue = FakeAccessibilityFeatures(
        disableAnimations: still,
      );
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }

  // the Library over four watching titles, Title 0 to Title 3
  Future<void> openLibrary(WidgetTester tester) async {
    final router = buildRouter();
    addTearDown(router.dispose);
    await tester.pumpWidget(
      detailApp(
        router,
        actions: edits,
        rows: [
          for (var i = 0; i < 4; i++)
            listedRow('$i', 'watching', name: 'Title $i'),
        ],
      ),
    );
    await tester.pump(Timings.windowRestoreSettle);
    await runFrames(tester);
  }

  Future<void> openTitle(WidgetTester tester) async {
    await pushInApp(
      tester,
      buildTitlePath(frierenId),
      (router) => detailApp(
        router,
        actions: edits,
        page: DetailPageData(details: frierenDetails(), entry: frierenEntry),
      ),
    );
    await runFrames(tester);
    await runFrames(tester);
  }

  Future<void> rightClickTitle(WidgetTester tester) async {
    await tester.tap(find.text('Title 0'), buttons: kSecondaryButton);
    await runFrames(tester);
  }

  Future<void> openSheet(WidgetTester tester) async {
    // the row of sections has a More of its own
    await tester.tap(
      find.descendant(
        of: find.byType(EntryMoreKey),
        matching: find.bySemanticsLabel('More'),
      ),
    );
    await runFrames(tester);
    await tester.tap(find.text('Edit entry'));
    await runFrames(tester);
  }

  Future<void> press(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    bool shift = false,
  }) async {
    if (shift) await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
    await tester.sendKeyEvent(key);
    if (shift) await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
    await tester.pump();
  }

  bool isFocusIn<T extends Widget>() =>
      FocusManager.instance.primaryFocus?.context
          ?.findAncestorWidgetOfExactType<T>() !=
      null;

  // the last scope of the tree is the panel's own, not the page's round it,
  // and nothing as big as the panel offers a press
  void checkScopeIs(WidgetTester tester, Finder panel) {
    final size = tester.getSize(panel);
    final nodes = listNodes(tester);
    final scope = nodes.lastWhere((node) => node.flagsCollection.scopesRoute);
    expect(scope.rect.size, size);
    for (final node in nodes.where((node) => node.rect.size == size)) {
      expect(node.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
    }
  }

  // Tab until the focus is in a T
  Future<FocusNode> tabTo<T extends Widget>(WidgetTester tester) async {
    for (var i = 0; i < 60 && !isFocusIn<T>(); i++) {
      await press(tester, LogicalKeyboardKey.tab);
    }
    expect(isFocusIn<T>(), isTrue);
    return FocusManager.instance.primaryFocus!;
  }

  // more presses than either has controls, so each way goes round
  Future<void> checkTabStaysIn<T extends Widget>(WidgetTester tester) async {
    expect(isFocusIn<T>(), isTrue, reason: 'as it opens');
    for (final shift in [false, true]) {
      final met = <FocusNode>{};
      for (var i = 0; i < 20; i++) {
        await press(tester, LogicalKeyboardKey.tab, shift: shift);
        expect(isFocusIn<T>(), isTrue, reason: 'shift $shift, press $i');
        met.add(FocusManager.instance.primaryFocus!);
      }
      expect(met.length, greaterThan(4));
    }
  }

  group('the quick panel', () {
    testWidgets('is a route named after its title, read once', (tester) async {
      final handle = tester.ensureSemantics();
      setAccess(tester);
      await openLibrary(tester);
      await rightClickTitle(tester);
      checkScopeIs(tester, find.byType(QuickPanel));
      expect(getRouteName(tester), 'Title 0');
      expect(nodesLabelled(tester, 'Title 0'), 1);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(getRouteName(tester), isNot('Title 0'));
      handle.dispose();
      expect(orphans, isEmpty);
    });

    testWidgets('keeps the focus while open and gives it back to its row', (
      tester,
    ) async {
      setAccess(tester);
      await openLibrary(tester);
      final row = await tabTo<LibraryGridCard>(tester);
      await press(tester, LogicalKeyboardKey.contextMenu);
      await runFrames(tester);
      await checkTabStaysIn<QuickPanel>(tester);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(find.byType(QuickPanel), findsNothing);
      expect(FocusManager.instance.primaryFocus, row);
      expect(isFocusIn<LibraryRowMenu>(), isTrue);
    });

    testWidgets('a press on the dim closes it and does not reach the page', (
      tester,
    ) async {
      setAccess(tester);
      await openLibrary(tester);
      await rightClickTitle(tester);
      final other = tester.getCenter(find.text('Title 3'));
      expect(tester.getRect(find.byType(QuickPanel)).contains(other), isFalse);
      await tester.tapAt(other);
      await runFrames(tester);
      expect(find.byType(QuickPanel), findsNothing);
      expect(find.byType(LibraryGridCard), findsNWidgets(4));
      expect(edits.calls, isEmpty);
      // the same press opens the title once nothing is over it
      await tester.tapAt(other);
      await runFrames(tester);
      expect(find.byType(LibraryGridCard), findsNothing);
    });

    testWidgets('its dim is a named button to a screen reader', (tester) async {
      final handle = tester.ensureSemantics();
      setAccess(tester);
      await openLibrary(tester);
      await rightClickTitle(tester);
      final dim = listNodes(tester)
          .singleWhere((node) => node.label == 'Close panel');
      expect(dim.flagsCollection.isButton, isTrue);
      dim.owner!.performAction(dim.id, SemanticsAction.tap);
      await runFrames(tester);
      expect(find.byType(QuickPanel), findsNothing);
      handle.dispose();
      expect(orphans, isEmpty);
    });
  });

  group('the Your entry sheet', () {
    testWidgets('is a route named by its title, read once', (tester) async {
      final handle = tester.ensureSemantics();
      setAccess(tester);
      await openTitle(tester);
      await openSheet(tester);
      checkScopeIs(tester, find.byType(SheetPanel));
      expect(getRouteName(tester), 'Your entry');
      expect(nodesLabelled(tester, 'Your entry'), 1);
      final labels = listNodes(tester).map((node) => node.label);
      expect(labels, containsAll(['Cancel', 'Done']));
      // everything a screen reader can press has a name
      final unnamed = listNodes(tester).where(
        (node) =>
            node.getSemanticsData().hasAction(SemanticsAction.tap) &&
            node.label.isEmpty,
      );
      expect(unnamed, isEmpty);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(getRouteName(tester), isNot('Your entry'));
      handle.dispose();
      expect(orphans, isEmpty);
    });

    testWidgets('keeps the focus while open and gives it back to More', (
      tester,
    ) async {
      setAccess(tester);
      await openTitle(tester);
      final more = await tabTo<EntryMoreKey>(tester);
      await press(tester, LogicalKeyboardKey.enter);
      await runFrames(tester);
      // the menu's first row, Edit entry
      await press(tester, LogicalKeyboardKey.tab);
      await press(tester, LogicalKeyboardKey.enter);
      await runFrames(tester);
      await checkTabStaysIn<YourEntrySheet>(tester);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(find.byType(AppSheet), findsNothing);
      expect(FocusManager.instance.primaryFocus, more);
    });

    testWidgets('opened with the mouse it takes the focus and Escape', (
      tester,
    ) async {
      setAccess(tester);
      await openTitle(tester);
      await openSheet(tester);
      expect(isFocusIn<YourEntrySheet>(), isTrue);
      // the calendar over it goes first
      await tester.tap(find.text('6 Oct 2023').last);
      await runFrames(tester);
      expect(find.text('October 2023'), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(find.text('October 2023'), findsNothing);
      expect(find.byType(AppSheet), findsOneWidget);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(find.byType(AppSheet), findsNothing);
    });

    testWidgets('a press on the dim closes it and does not reach the page', (
      tester,
    ) async {
      setAccess(tester);
      await openTitle(tester);
      final score = tester.getCenter(
        find.byWidgetPredicate(
          (w) => w is Pressable && w.label == 'Your score',
        ),
      );
      await openSheet(tester);
      expect(tester.getRect(find.byType(SheetPanel)).contains(score), isFalse);
      await tester.tapAt(score);
      await runFrames(tester);
      expect(find.byType(AppSheet), findsNothing);
      expect(find.byType(StarRating), findsNothing);
      expect(edits.calls, isEmpty);
      // the same press opens the stars once nothing is over it
      await tester.tapAt(score);
      await runFrames(tester);
      expect(find.byType(StarRating), findsOneWidget);
    });

    testWidgets('its note and its date are named', (tester) async {
      final handle = tester.ensureSemantics();
      setAccess(tester);
      await openTitle(tester);
      await openSheet(tester);
      final nodes = listNodes(tester);
      final note = nodes.singleWhere((n) => n.flagsCollection.isTextField);
      expect(note.label, 'Note');
      expect(note.value, frierenEntry.notes);
      final date = nodes.singleWhere((n) => n.label.contains('6 Oct 2023'));
      expect(date.label, startsWith('Started'));
      expect(date.flagsCollection.isButton, isTrue);
      handle.dispose();
    });
  });

  // Sort lies over the page without covering it, so the page stays there for
  // a screen reader (DECISIONS "The page behind a modal, round 2")
  testWidgets('with Sort open the page is still in the tree', (tester) async {
    final handle = tester.ensureSemantics();
    setAccess(tester);
    await openLibrary(tester);
    expect(nodesLabelled(tester, 'Your score'), 0);
    await tester.tap(find.bySemanticsLabel(RegExp('^Sort')));
    await runFrames(tester);
    expect(nodesLabelled(tester, 'Your score'), 1);
    for (var i = 0; i < 4; i++) {
      expect(nodesLabelled(tester, 'Title $i'), 1);
    }
    handle.dispose();
    expect(orphans, isEmpty);
  });

  for (final (name, textScale, still) in [
    ('with reduced motion', 1.0, true),
    ('at 150% text', 1.5, false),
  ]) {
    testWidgets('$name both hide the page, keep their own controls and give '
        'the page back', (tester) async {
      final handle = tester.ensureSemantics();
      setAccess(tester, textScale: textScale, still: still);
      await openLibrary(tester);
      await rightClickTitle(tester);
      expect(nodesLabelled(tester, 'Title 3'), 0);
      for (final said in ['Open details', 'On hold', 'Remove from list']) {
        expect(nodesLabelled(tester, said), 1, reason: said);
      }
      expect(isFocusIn<QuickPanel>(), isTrue);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(nodesLabelled(tester, 'Title 3'), 1);

      await tester.pumpWidget(const SizedBox());
      await openTitle(tester);
      await openSheet(tester);
      expect(nodesLabelled(tester, 'More'), 0);
      for (final said in ['Cancel', 'Done', 'Remove from list']) {
        expect(nodesLabelled(tester, said), 1, reason: said);
      }
      expect(isFocusIn<YourEntrySheet>(), isTrue);
      await press(tester, LogicalKeyboardKey.escape);
      await runFrames(tester);
      expect(nodesLabelled(tester, 'More'), greaterThan(0));
      expect(tester.takeException(), isNull);
      handle.dispose();
      expect(orphans, isEmpty);
    });
  }
}
