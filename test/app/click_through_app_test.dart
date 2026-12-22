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
import 'package:konsou/app/routes.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/app_menu.dart';
import 'package:konsou/components/app_sheet.dart';
import 'package:konsou/components/date_field.dart';
import 'package:konsou/components/notes_field.dart';
import 'package:konsou/components/typed_count.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/main.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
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
// what a press does while a menu is open somewhere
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

  Future<void> pumpApp(WidgetTester tester, {bool onDetail = false}) async {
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

  Future<void> openMoreStatuses(WidgetTester tester, Finder row) async {
    await pressAt(tester, tester.getCenter(row), buttons: kSecondaryButton);
    await press(tester, inPanel(find.text('More statuses')));
    expect(find.text('Not interested'), findsOneWidget);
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

  testWidgets('with More statuses open, the quick panel\'s episode count and '
      'Wrong title only close it', (tester) async {
    await pumpApp(tester, onDetail: true);
    await openMoreStatuses(tester, find.text('Alpha').last);
    await press(tester, inPanel(find.byType(TypedCount)));
    expect(field, findsNothing);
    await press(tester, inPanel(find.text('More statuses')));
    await press(tester, inPanel(find.text('Wrong title')));
    expect(find.text('Not interested'), findsNothing);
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

  testWidgets('a status picked under More statuses in Quick search leaves the '
      'search open', (tester) async {
    await pumpApp(tester);
    await openSearchOverSort(tester);
    await openMoreStatuses(tester, find.text('Alpha').last);
    await press(tester, find.text('Dropped'));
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
}
