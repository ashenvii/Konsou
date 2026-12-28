import 'dart:async';
import 'dart:io';

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/rate_panel.dart';
import 'package:konsou/app/score_key.dart';
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/app_sheet.dart';
import 'package:konsou/components/date_field.dart';
import 'package:konsou/components/find_field.dart';
import 'package:konsou/components/heading_switcher.dart';
import 'package:konsou/components/notes_field.dart';
import 'package:konsou/components/open_layer.dart';
import 'package:konsou/components/typed_count.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/detail/streamer_mode.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/main.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_sort_key.dart';
import 'package:konsou/screens/library/quick_panel.dart';
import 'package:konsou/search/entry_search.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/detail_app.dart';
import '../support/detail_rows.dart';
import '../support/library_rows.dart';
import '../support/library_screen_app.dart';
import '../support/pump_widget.dart';
import '../support/quick_panel.dart';
import '../support/render_png.dart' show loadAppFonts;
import '../support/test_services.dart';

class _Linking implements PageLinking {
  final unlinked = <String>[];

  @override
  Future<void> replaceWrongTitle(
    String entryId, {
    void Function()? onUnlinked,
  }) async => unlinked.add(entryId);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

// the whole app over one title, Alpha, which Quick search has under Recent:
// what a press or a key does while a menu is open somewhere
void main() {
  const window = Size(1280, 2600);
  // a bare part of the window, right of the page's controls
  const bare = Offset(1250, 2550);
  const titlePath = '/title/$frierenId';

  late Databases databases;
  late Directory folder;
  late FakeEdits edits;
  late _Linking linking;
  late GoRouter router;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    mockWindowBounds(window);
    edits = FakeEdits();
    linking = _Linking();
    folder = Directory.systemTemp.createTempSync('konsou_click_through');
    databases = await openDatabases(folder);
    await addEntry(databases, 'a', malId: frierenId, name: 'Alpha');
    await EntrySearch(databases).addPick((entryId: 'a', malId: null));
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  // fixed frames: a skeleton never lets the page settle
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 200));
    }
  }

  // two titles of the page's own story, Alpha and one more
  WatchOrderRow part(int malId, String name, String entryId) => WatchOrderRow(
    malId: malId,
    name: name,
    isExtra: false,
    isOpenTitle: malId == frierenId,
    entryId: entryId,
    status: EntryStatus.watching,
  );

  Future<void> pumpApp(
    WidgetTester tester, {
    bool onDetail = false,
    Set<int> hidden = const {},
  }) async {
    await loadAppFonts();
    setWindow(tester, window);
    router = buildRouter();
    addTearDown(router.dispose);
    final row = buildRow('a', name: 'Alpha', malId: frierenId, episodes: 12);
    final order = WatchOrder([
      part(frierenId, 'Alpha', 'a'),
      part(2, 'B', 'b'),
    ]);
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(
            buildOfflineServices(databases, folder),
          ),
          ...screenOverrides(edits),
          coverStoreProvider.overrideWithValue(null),
          hiddenTitlesProvider.overrideWithBuild((ref, notifier) => hidden),
          libraryRowsProvider.overrideWith((ref) async => [row]),
          // never read here, so each row shows its own entry
          shownEntryProvider.overrideWithBuild(
            (ref, notifier) => Completer<ShownEntries>().future,
          ),
          pageLinkingProvider.overrideWithValue(linking),
          detailPageProvider(frierenId, entryId: 'a').overrideWithBuild(
            (ref, notifier) =>
                DetailPageData(details: frierenDetails(), entry: frierenEntry),
          ),
          watchOrderProvider(frierenId).overrideWith((ref) async => order),
          recommendedTitlesProvider(frierenId).overrideWith((ref) async => []),
          earlierRemindersProvider(frierenEntry.entryId)
              .overrideWith((ref) async => []),
        ],
        child: KonsouApp(router: router),
      ),
    );
    await tester.pump(Timings.windowRestoreSettle);
    await libraryContainer(tester)
        .read(libraryLayoutChoiceProvider.notifier)
        .select(LibraryLayout.list);
    if (onDetail) unawaited(router.push('$titlePath?entry=a'));
    await settle(tester);
  }

  Future<void> pressAt(
    WidgetTester tester,
    Offset at, {
    int buttons = kPrimaryButton,
    PointerDeviceKind kind = PointerDeviceKind.mouse,
  }) async {
    await tester.tapAt(at, buttons: buttons, kind: kind);
    await settle(tester);
  }

  Future<void> press(WidgetTester tester, Finder finder) =>
      pressAt(tester, tester.getCenter(finder));

  String location() =>
      router.routerDelegate.currentConfiguration.last.matchedLocation;

  Finder labelled(String label) => find.bySemanticsLabel(label);
  final sortKey = find.byType(LibrarySortKey);
  final sortMenu = find.text('Name');
  final panel = find.byType(QuickPanel);
  final yourScore = find.byType(ScoreKey);
  Finder inPanel(Finder finder) => find.descendant(of: panel, matching: finder);
  final field = find.descendant(
    of: find.byType(TypedCount),
    matching: find.byType(EditableText),
  );

  Future<void> openStatusMenu(WidgetTester tester) async {
    await press(
      tester,
      find
          .descendant(
            of: find.byType(EntryControls),
            matching: find.text('Watching'),
          )
          .first,
    );
    expect(find.byType(AppMenu), findsOneWidget);
  }

  Future<void> openScore(WidgetTester tester, Finder row) async {
    await pressAt(tester, tester.getCenter(row), buttons: kSecondaryButton);
    await press(tester, inPanel(yourScore));
    expect(find.byType(RatePanel), findsOneWidget);
  }

  // Sort left open, then Ctrl+K over it
  Future<void> openSearchOverSort(WidgetTester tester) async {
    await press(tester, sortKey);
    expect(sortMenu, findsOneWidget);
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    // Recent is read from real files
    await realTime(tester, rounds: 4);
    await settle(tester);
  }

  bool searchOpen(WidgetTester tester) =>
      ProviderScope.containerOf(tester.element(find.byType(AppCheckbox).last))
          .read(quickSearchProvider)
          .open;

  for (final (name, buttons, kind) in [
    ('click', kPrimaryButton, PointerDeviceKind.mouse),
    ('right click', kSecondaryButton, PointerDeviceKind.mouse),
    ('tap', kPrimaryButton, PointerDeviceKind.touch),
  ]) {
    testWidgets('with Sort open, a $name on a checkbox closes Sort and leaves '
        'the row alone', (tester) async {
      await pumpApp(tester);
      await press(tester, sortKey);
      final box = tester.getCenter(find.byType(AppCheckbox));
      await pressAt(tester, box, buttons: buttons, kind: kind);
      expect(sortMenu, findsNothing);
      expect(edits.calls, isEmpty);
      expect(panel, findsNothing);
      expect(location(), '/');
      await pressAt(tester, box, kind: kind);
      expect(edits.calls, ['status a completed']);
    });
  }

  for (final kind in [PointerDeviceKind.mouse, PointerDeviceKind.touch]) {
    testWidgets(
      'with Sort open, a press on a title by $kind only closes Sort',
      (tester) async {
        await pumpApp(tester);
        final title = tester.getCenter(find.byType(LibraryListRow));
        for (final buttons in [
          kPrimaryButton,
          if (kind == PointerDeviceKind.mouse) kSecondaryButton,
        ]) {
          await press(tester, sortKey);
          await pressAt(tester, title, buttons: buttons, kind: kind);
          expect(sortMenu, findsNothing);
          expect(panel, findsNothing);
          expect(location(), '/');
        }
        await pressAt(tester, title, kind: kind);
        expect(location(), isNot('/'));
      },
    );
  }

  testWidgets('with Sort open, another page is one press away', (tester) async {
    await pumpApp(tester);
    await press(tester, sortKey);
    await press(tester, labelled('Discover'));
    expect(sortMenu, findsNothing);
    expect(location(), '/discover');
  });

  testWidgets('with the status menu open, a franchise checkbox and the '
      'episode count only close it', (tester) async {
    await pumpApp(tester, onDetail: true);
    await openStatusMenu(tester);
    await press(tester, find.byType(AppCheckbox).last);
    expect(find.byType(AppMenu), findsNothing);
    expect(location(), titlePath);
    await openStatusMenu(tester);
    await press(tester, find.byType(TypedCount));
    expect(find.byType(AppMenu), findsNothing);
    expect(field, findsNothing);
    expect(edits.calls, isEmpty);
  });

  testWidgets('Streamer mode takes an adult name off the quick panel', (
    tester,
  ) async {
    await pumpApp(tester, hidden: {frierenId});
    await pressAt(
      tester,
      tester.getCenter(find.byType(LibraryListRow)),
      buttons: kSecondaryButton,
    );
    expect(inPanel(find.text(hiddenTitleName)), findsOneWidget);
    expect(find.textContaining('Alpha', findRichText: true), findsNothing);
    expect(find.text(frierenDetails().name), findsNothing);
  });

  testWidgets('with Your score open, the quick panel\'s episode count and '
      'Wrong title only close it', (tester) async {
    await pumpApp(tester, onDetail: true);
    await openScore(tester, find.text('Alpha').last);
    await press(tester, inPanel(find.byType(TypedCount)));
    expect(field, findsNothing);
    await press(tester, inPanel(yourScore));
    await press(tester, inPanel(find.text('Wrong title')));
    expect(find.byType(RatePanel), findsNothing);
    expect(linking.unlinked, isEmpty);
    expect(panel, findsOneWidget);
  });

  testWidgets('Quick search closes the menu it opens over, and its checkbox '
      'and its panel\'s dim work', (tester) async {
    await pumpApp(tester);
    await openSearchOverSort(tester);
    expect(sortMenu, findsNothing);
    await press(tester, find.byType(AppCheckbox).last);
    expect(edits.calls, ['status a completed']);
    expect(location(), '/');
    await pressAt(
      tester,
      tester.getCenter(find.text('Alpha').last),
      buttons: kSecondaryButton,
    );
    expect(panel, findsOneWidget);
    await pressAt(tester, bare);
    expect(panel, findsNothing);
    expect(searchOpen(tester), isTrue);
  });

  testWidgets('a status picked in the quick panel in Quick search leaves the '
      'search open', (tester) async {
    await pumpApp(tester);
    await openSearchOverSort(tester);
    final row = tester.getCenter(find.text('Alpha').last);
    await pressAt(tester, row, buttons: kSecondaryButton);
    await press(tester, inPanel(find.text('Dropped')));
    expect(edits.calls, ['status a dropped']);
    expect(searchOpen(tester), isTrue);
  });

  testWidgets('a title opened from Quick search over an open menu can be '
      'edited', (tester) async {
    await pumpApp(tester);
    await openSearchOverSort(tester);
    await press(tester, find.text('Alpha').last);
    expect(location(), titlePath);
    await press(tester, labelled('One episode more'));
    expect(edits.calls, ['episode a']);
  });

  testWidgets('a click beside the toast\'s review closes it though Sort was '
      'open', (tester) async {
    await pumpApp(tester);
    final host = libraryContainer(tester).read(toastHostProvider.notifier);
    const offer = ReviewOffer(
      entryId: 'a',
      titles: [EarlierTitle(malId: 1, name: 'First', isExtra: false)],
    );
    host.show(ToastMessage('Completed', review: offer));
    await press(tester, sortKey);
    await press(tester, find.text('Review'));
    expect(find.text('First'), findsOneWidget);
    await pressAt(tester, bare);
    final reviewing = find.text('First').evaluate().isNotEmpty;
    // no timer is left running
    host.dismiss();
    await settle(tester);
    expect(reviewing, isFalse);
  });

  testWidgets('with the date picker open, Remove only closes it and Done '
      'closes the sheet', (tester) async {
    await pumpApp(tester, onDetail: true);
    await press(tester, labelled('More').first);
    await press(tester, find.text('Edit entry'));
    await press(tester, find.byType(DateField));
    expect(labelled('Next month'), findsOneWidget);
    // the row's right end, clear of the picker over its left
    final right = tester.getRect(find.byType(NotesField)).right - 8;
    final row = tester.getCenter(find.text('Remove from list')).dy;
    await pressAt(tester, Offset(right, row));
    expect(labelled('Next month'), findsNothing);
    expect(edits.calls, isEmpty);
    await press(tester, find.byType(DateField));
    await press(tester, find.text('Done'));
    expect(find.byType(AppSheet), findsNothing);
  });

  Future<void> key(
    WidgetTester tester,
    LogicalKeyboardKey key, {
    LogicalKeyboardKey? held,
  }) async {
    if (held != null) await tester.sendKeyDownEvent(held);
    await tester.sendKeyEvent(key);
    if (held != null) await tester.sendKeyUpEvent(held);
    await settle(tester);
  }

  // the heading's word, which opens the statuses
  final heading = find.byType(HeadingSwitcher);

  testWidgets('with the filters beside it, the page keeps its keys', (
    tester,
  ) async {
    await pumpApp(tester);
    // by touch, which leaves the mouse free to hover
    await pressAt(
      tester,
      tester.getCenter(labelled('Filter').first),
      kind: PointerDeviceKind.touch,
    );
    await settle(tester);
    expect(OpenLayer.isAnyOpen, isFalse);
    final row = tester.getRect(find.byType(LibraryListRow));
    final mouse = await hoverMouse(tester);
    await mouse.moveTo(row.centerLeft + const Offset(200, 0));
    await settle(tester);
    await key(tester, LogicalKeyboardKey.digit3);
    expect(edits.calls, ['status a completed']);
  });

  for (final (name, opener, across) in [
    ('Sort', () => sortKey, 0.25),
    ('Display', () => labelled('Display, List view'), 0.25),
    ('the heading menu', () => heading, 0.6),
  ]) {
    testWidgets('with $name open, the Library\'s keys do nothing to the page '
        'behind it', (tester) async {
      await pumpApp(tester);
      // by touch, which leaves the mouse free to hover
      await pressAt(
        tester,
        tester.getCenter(opener().first),
        kind: PointerDeviceKind.touch,
      );
      expect(OpenLayer.isAnyOpen, isTrue);
      final row = tester.getRect(find.byType(LibraryListRow));
      final mouse = await hoverMouse(tester);
      // over the row, clear of what is open
      await mouse.moveTo(Offset(row.left + row.width * across, row.center.dy));
      await settle(tester);
      final library = libraryContainer(tester);
      expect(library.read(libraryHoveredRowProvider), 'a');
      await key(tester, LogicalKeyboardKey.digit3);
      await key(tester, LogicalKeyboardKey.numpad3);
      await key(tester, LogicalKeyboardKey.numpadAdd);
      await key(tester, LogicalKeyboardKey.contextMenu);
      await key(
        tester,
        LogicalKeyboardKey.digit2,
        held: LogicalKeyboardKey.altLeft,
      );
      await key(
        tester,
        LogicalKeyboardKey.keyF,
        held: LogicalKeyboardKey.controlLeft,
      );
      expect(edits.calls, isEmpty);
      expect(panel, findsNothing);
      expect(library.read(libraryTabChoiceProvider), LibraryTab.all);
      expect(find.byType(FindField), findsNothing);
      expect(OpenLayer.isAnyOpen, isTrue);
      // closed again, the row under the pointer has the keys back
      await key(tester, LogicalKeyboardKey.escape);
      expect(OpenLayer.isAnyOpen, isFalse);
      await key(tester, LogicalKeyboardKey.digit3);
      expect(edits.calls, ['status a completed']);
    });
  }

  testWidgets('a menu opened by the mouse takes the keyboard from the row that '
      'had it', (tester) async {
    await pumpApp(tester);
    bool onRow() =>
        FocusManager.instance.primaryFocus?.context
            ?.findAncestorWidgetOfExactType<LibraryListRow>() !=
        null;
    for (var i = 0; i < 40 && !onRow(); i++) {
      await key(tester, LogicalKeyboardKey.tab);
    }
    expect(onRow(), isTrue);
    await press(tester, heading);
    expect(onRow(), isFalse);
    await key(tester, LogicalKeyboardKey.enter);
    await key(tester, LogicalKeyboardKey.space);
    expect(location(), '/');
    expect(edits.calls, isEmpty);
    // it closes, and the row has the keyboard again
    await key(tester, LogicalKeyboardKey.escape);
    expect(onRow(), isTrue);
  });

  testWidgets('the quick panel\'s keys act on its own title, and not while a '
      'menu of its own is open', (tester) async {
    await pumpApp(tester);
    final row = tester.getRect(find.byType(LibraryListRow));
    await pressAt(tester, row.center, buttons: kSecondaryButton);
    await key(tester, LogicalKeyboardKey.digit3);
    expect(edits.calls, ['status a completed']);
    await press(tester, inPanel(yourScore));
    await key(tester, LogicalKeyboardKey.digit4);
    await key(tester, LogicalKeyboardKey.delete);
    expect(edits.calls, hasLength(1));
    await key(tester, LogicalKeyboardKey.escape);
    expect(panel, findsOneWidget);
    // a number typed as the count is the count's
    await press(tester, inPanel(find.byType(TypedCount)));
    await key(tester, LogicalKeyboardKey.digit4);
    expect(edits.calls, hasLength(1));
    await key(tester, LogicalKeyboardKey.escape);
    expect(field, findsNothing);
    await key(tester, LogicalKeyboardKey.digit4);
    expect(edits.calls.last, 'status a onHold');
    expect(edits.calls, hasLength(2));
  });

  testWidgets('the app hears its keys after Quick search closes', (
    tester,
  ) async {
    await pumpApp(tester);
    final container = ProviderScope.containerOf(
      tester.element(find.byType(LibraryListRow).first),
    );
    Future<void> pressCtrlK() async {
      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.keyK);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      await settle(tester);
    }

    bool isOpen() => container.read(quickSearchProvider).open;
    await pressCtrlK();
    expect(isOpen(), isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await settle(tester);
    expect(isOpen(), isFalse);
    await pressCtrlK();
    expect(isOpen(), isTrue);
    await tester.tapAt(bare);
    await settle(tester);
    expect(isOpen(), isFalse);
    await pressCtrlK();
    expect(isOpen(), isTrue);
  });
}
