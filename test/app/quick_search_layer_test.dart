import 'dart:convert';
import 'dart:io';

import 'package:konsou/screens/library/quick_panel.dart';
import 'package:konsou/components/icon_square_button.dart';
import 'package:konsou/components/cover_image.dart';
import 'package:flutter/gestures.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull, Column;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/components/back_guard.dart';
import 'package:konsou/app/quick_search_bar.dart';
import 'package:konsou/app/quick_search_layer.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/shell/quick_search_field.dart';
import 'package:konsou/library/quick_search.dart' show quickLimit;
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/search/entry_search.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/components/app_checkbox.dart';
import 'package:konsou/components/focus_ring.dart';
import 'package:konsou/components/skeleton_lines.dart';
import 'package:konsou/screens/library/library_row_menu.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';

import '../support/render_png.dart' show loadAppFonts;
import '../support/semantics_spy.dart';
import '../support/semantics_tree.dart';
import '../support/test_services.dart';
import '../support/quick_panel.dart';
import '../support/pump_widget.dart';

import 'package:konsou/design/timings.dart';

Map<String, dynamic> _page(int id, String title) => {
  'node': {
    'id': id,
    'title': title,
    'media_type': 'tv',
    'status': 'finished_airing',
    'num_episodes': 12,
    'start_date': '2023-09-29',
    'alternative_titles': <String, dynamic>{},
  },
};

void main() {
  SemanticsSpyBinding();
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;

  setUp(() async {
    orphans.clear();
    folder = Directory.systemTemp.createTempSync('konsou_quick_layer_test');
    databases = await openDatabases(folder);
    final record = databases.record;
    await record
        .into(record.entry)
        .insert(
          EntryCompanion.insert(
            entryId: 'a',
            status: 'completed',
            addedAt: 1,
            progressChangedAt: 1,
            name: const Value('Frieren'),
          ),
        );
    // picked before, so Recent has a row on the first open
    await EntrySearch(databases).addPick((entryId: 'a', malId: null));
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({
          'data': (request.url.queryParameters['offset'] ?? '0') == '0'
              ? [
                  _page(5, 'Frieren Recap'),
                  _page(6, 'Frieren Prologue'),
                  for (var i = 1; i <= 10; i++)
                    _page(10 + i, 'Frieren Extra $i'),
                ]
              : <Map<String, dynamic>>[],
        }),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    container = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(
          buildServices(databases, folder, client: client),
        ),
        hiddenTitlesProvider.overrideWithBuild((ref, notifier) => const {}),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  Future<void> pumpLayer(WidgetTester tester) async {
    await loadAppFonts();
    setWindow(tester, const Size(1100, 700));
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MediaQuery(
          data: const MediaQueryData(size: Size(1100, 700)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => Column(
                    children: [
                      SizedBox(
                        height: Tokens.barHeight,
                        child: QuickSearchBar(),
                      ),
                      Expanded(
                        child: Stack(
                          children: [
                            Semantics(
                              label: 'Page behind',
                              child: const SizedBox.expand(),
                            ),
                            QuickSearchLayer(),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // the databases are real files, so their reads need real time
  Future<void> openIt(WidgetTester tester) async {
    await tester.runAsync(
      () => container.read(quickSearchProvider.notifier).open(),
    );
    await tester.pump();
    // the field and panel spring open before anything is measured
    await tester.pump(const Duration(seconds: 1));
  }

  // the answer is saved before it is shown, and each step of the save needs
  // real time and then a pump to carry on
  Future<void> settleSearch(WidgetTester tester) async {
    for (var round = 0; round < 80; round++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump();
      if (!container.read(quickSearchProvider).searching) return;
    }
  }

  Future<void> typeIt(WidgetTester tester, String text) async {
    await tester.enterText(find.byType(EditableText), text);
    await tester.pump();
    // the pause before the online search, then the search and its lookups
    await tester.pump(Timings.searchDebounce);
    await settleSearch(tester);
    // the rows that replace the skeleton rise into place: one frame starts
    // each row's spring, the next lands it
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> searchFrieren(WidgetTester tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
  }

  // a search for frieren, with the panel of its first row open
  Future<void> openPanel(WidgetTester tester) async {
    await searchFrieren(tester);
    await tester.tap(find.bySemanticsLabel('More').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('Back closes an open panel, then the search, then is the '
      "page's again", (tester) async {
    await openPanel(tester);
    final search = container.read(quickSearchProvider.notifier);
    expect(search.menuOpen, isTrue);
    expect(BackGuard.takeBack(), isTrue);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(search.menuOpen, isFalse);
    expect(container.read(quickSearchProvider).open, isTrue);

    expect(BackGuard.takeBack(), isTrue);
    expect(container.read(quickSearchProvider).open, isFalse);
    // the panel is still leaving
    await tester.pump();
    expect(BackGuard.takeBack(), isFalse);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a title opened is in Recent next time, until Clear', (
    tester,
  ) async {
    await searchFrieren(tester);
    await tester.tap(find.textContaining('Recap', findRichText: true));
    await settleSearch(tester);
    await openIt(tester);
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('Recap', findRichText: true), findsOneWidget);
    await tester.tap(find.text('Clear'));
    await settleSearch(tester);
    expect(find.textContaining('Recap', findRichText: true), findsNothing);
    expect(find.text('Clear'), findsNothing);
  });

  testWidgets('shows nothing until it is opened', (tester) async {
    await pumpLayer(tester);
    expect(find.text('Type a title'), findsNothing);
  });

  testWidgets('opens on the titles picked, with the footer', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    expect(find.text('Type a title'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Frieren'), findsOneWidget);
    expect(find.text('Browse all'), findsNothing);
    // not built yet, so there is no key for it
    expect(find.text('Screenshot'), findsNothing);
  });

  testWidgets('typing shows your list and everything else as one list', (
    tester,
  ) async {
    await pumpLayer(tester);
    await openIt(tester);
    await tester.enterText(find.byType(EditableText), 'frieren');
    await tester.pump();
    // skeleton rows hold the space; the list waits for MAL so both arrive
    // together
    expect(find.text('Frieren'), findsNothing);
    expect(find.text('Frieren Recap'), findsNothing);
    await tester.pump(Timings.searchDebounce);
    await settleSearch(tester);
    expect(find.text('Frieren'), findsOneWidget);
    expect(find.text('Your list'), findsNothing);
    expect(find.text('Frieren Recap'), findsOneWidget);
    expect(find.text('Frieren Extra 1'), findsOneWidget);
    // only a title on the list says its status
    expect(find.text('Completed'), findsOneWidget);
  });

  testWidgets('the highlighted row shows its keys', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    // the recent entry is completed, so its second key unticks it
    expect(find.text('Uncheck'), findsOneWidget);
    // a status the rows have not read yet: the key says what it will do
    await tester.runAsync(() => container.read(shownEntryProvider.future));
    container
        .read(shownEntryProvider.notifier)
        .press('a', EntryStatus.watching, 0);
    await tester.pump();
    expect(find.text('Complete'), findsOneWidget);
  });

  testWidgets('a title found online and added since shows on the list by its '
      'MAL title, before the search reads it again', (tester) async {
    await searchFrieren(tester);
    final rows = container.read(quickSearchProvider).rows;
    final recap = rows.indexWhere((row) => row.name == 'Frieren Recap');
    while (container.read(quickSearchProvider).focus < recap) {
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pump();
    }
    expect(find.text('Uncheck'), findsNothing);
    // the add's save writes its entry through, as the add does
    final record = databases.record;
    final saved = await tester.runAsync(
      () => (record.select(
        record.entry,
      )..where((row) => row.entryId.equals('a'))).getSingle(),
    );
    await tester.runAsync(() => container.read(shownEntryProvider.future));
    container
        .read(shownEntryProvider.notifier)
        .write(saved!.copyWith(entryId: 'b'), malId: 5);
    await tester.pump();

    expect(find.text('Uncheck'), findsOneWidget);
    final ticked = tester
        .widgetList<AppCheckbox>(find.byType(AppCheckbox))
        .where((box) => box.value == CheckValue.checked);
    // Frieren on the list, and the recap just added
    expect(ticked, hasLength(2));
    // its panel edits the entry the add made
    final menu = tester.widget<LibraryRowMenu>(
      find.byWidgetPredicate((w) => w is LibraryRowMenu && w.row.malId == 5),
    );
    expect(menu.row.current.entryId, 'b');
    expect(menu.row.current.status, EntryStatus.completed);
    expect(menu.onAdd, isNull);
  });

  testWidgets('a click on the closed field opens it', (tester) async {
    await pumpLayer(tester);
    await tester.tap(find.text('Search your list and all anime'));
    await settleSearch(tester);
    expect(container.read(quickSearchProvider).open, isTrue);
  });

  testWidgets('the page behind is out of the semantics tree while it is open', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpLayer(tester);
    expect(nodesLabelled(tester, 'Page behind'), 1);
    spyStep = 'open';
    await openIt(tester);
    expect(nodesLabelled(tester, 'Page behind'), 0);
    expect(nodesLabelled(tester, 'Frieren'), greaterThan(0));
    spyStep = 'close';
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(nodesLabelled(tester, 'Page behind'), 1);
    // the engine's tree can reach every node sent (Windows refuses an update
    // that cannot, one error a frame)
    expect(orphans, isEmpty);
    handle.dispose();
  });

  testWidgets('Escape closes it', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(container.read(quickSearchProvider).open, isFalse);
    expect(find.text('Type a title'), findsNothing);
  });

  Finder closedRing() => find.byWidgetPredicate((w) => w is FocusRing && w.on);

  testWidgets('a click opens it and a click away leaves no ring on it', (
    tester,
  ) async {
    await pumpLayer(tester);
    await tester.tap(find.text('Search your list and all anime'));
    await settleSearch(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(20, 600));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(container.read(quickSearchProvider).open, isFalse);
    expect(closedRing(), findsNothing);
  });

  testWidgets('opened from the keyboard, Escape gives the field its focus '
      'back, ring and all', (tester) async {
    await pumpLayer(tester);
    focusAround(tester, find.byKey(QuickSearchField.boxKey));
    await tester.pump();
    await tester.pump();
    expect(closedRing(), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await settleSearch(tester);
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(closedRing(), findsOneWidget);
  });

  testWidgets('the arrow keys move the highlight', (tester) async {
    await searchFrieren(tester);
    expect(container.read(quickSearchProvider).focus, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(container.read(quickSearchProvider).focus, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(container.read(quickSearchProvider).focus, 0);
  });

  testWidgets('the list ends at ten rows with nothing to load', (tester) async {
    await searchFrieren(tester);
    expect(find.textContaining('Show'), findsNothing);
    expect(find.text('Frieren Extra 9'), findsNothing);
    expect(container.read(quickSearchProvider).rows, hasLength(quickLimit));
  });

  testWidgets('picking a status keeps the panel and the search open', (
    tester,
  ) async {
    await openPanel(tester);
    expect(find.text('Open details'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Planned').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // as in the Library, the panel stays so the change shows in it
    expect(find.text('Open details'), findsOneWidget);
    expect(container.read(quickSearchProvider).open, isTrue);
  });

  testWidgets('the three dots open the panel under themselves, a right click '
      'beside the cover', (tester) async {
    await searchFrieren(tester);
    final dots = tester.getRect(find.byType(IconSquareButton).first);
    await tester.tap(find.bySemanticsLabel('More').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final under = tester.getRect(find.byType(QuickPanel));
    expect(under.right, dots.right);
    expect(under.top, greaterThan(dots.bottom));
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final cover = tester.getRect(find.byType(CoverImage).first);
    await tester.tapAt(cover.center, buttons: kSecondaryButton);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final beside = tester.getRect(find.byType(QuickPanel));
    expect(beside.left, cover.right + Tokens.besideGap);
  });

  testWidgets('Escape closes the panel first, then the search', (tester) async {
    await openPanel(tester);
    expect(find.text('Open details'), findsOneWidget);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsNothing);
    expect(container.read(quickSearchProvider).open, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    expect(container.read(quickSearchProvider).open, isFalse);
  });

  testWidgets('a click on the panel backdrop closes only the panel', (
    tester,
  ) async {
    await openPanel(tester);
    await tester.tapAt(const Offset(1050, 650));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsNothing);
    expect(container.read(quickSearchProvider).open, isTrue);
  });

  testWidgets('the keys return to the field after the panel closes', (
    tester,
  ) async {
    await openPanel(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(container.read(quickSearchProvider).focus, 1);
    await typeIt(tester, 'frieren r');
    expect(container.read(quickSearchProvider).query, 'frieren r');
  });

  testWidgets('the Menu key opens the panel of the highlighted row', (
    tester,
  ) async {
    await searchFrieren(tester);
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsOneWidget);
  });

  testWidgets('a right click on a row opens its panel', (tester) async {
    await searchFrieren(tester);
    await rightClick(tester, 'Frieren');
    expect(find.text('Open details'), findsOneWidget);
  });

  testWidgets('a finger that holds a row opens its panel', (tester) async {
    await searchFrieren(tester);
    await tester.longPress(
      find.textContaining('Recap', findRichText: true).first,
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsOneWidget);
    expect(container.read(quickSearchProvider).open, isTrue);
  });

  testWidgets('a right click on a title not on the list opens the same panel', (
    tester,
  ) async {
    await searchFrieren(tester);
    await rightClick(tester, 'Frieren Recap');
    // the panel of a title on the list, told it is not on it yet
    expect(find.text('Open details'), findsOneWidget);
    expect(find.text('Remove from list'), findsOneWidget);
    expect(find.text('Episode'), findsOneWidget);
    // picking a status adds the title; the panel stays up, now on the list
    await tester.tap(find.bySemanticsLabel('Watching').first);
    // the save runs on real files, so real time and frames take turns
    await realTime(tester);
    expect(container.read(quickSearchProvider).open, isTrue);
    final record = databases.record;
    final added = await tester.runAsync(
      () => (record.select(
        record.entryReference,
      )..where((ref) => ref.providerId.equals(5))).get(),
    );
    expect(added, isNotEmpty);
    expect(find.text('Open details'), findsOneWidget);
    // the toast of the add leaves
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('episodes added in the panel keep their count once saved', (
    tester,
  ) async {
    await searchFrieren(tester);
    await rightClick(tester, 'Frieren Recap');
    await tester.tap(find.bySemanticsLabel('Watching').first);
    await realTime(tester);
    await checkEpisodesKept(tester, container);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a new word holds skeleton rows, not the old rows, until its '
      'answer is in', (tester) async {
    await searchFrieren(tester);
    expect(find.text('Frieren Recap'), findsOneWidget);
    await tester.enterText(find.byType(EditableText), 'frieren r');
    await tester.pump();
    expect(find.text('Frieren Recap'), findsNothing);
    expect(find.byType(SkeletonLines), findsWidgets);
    await tester.pump(Timings.searchDebounce);
    await settleSearch(tester);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(SkeletonLines), findsNothing);
    expect(find.text('Frieren Recap', findRichText: true), findsOneWidget);
  });
}
