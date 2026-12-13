import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull, Column;
import 'package:flutter/gestures.dart'
    show PointerDeviceKind, kSecondaryMouseButton;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:konsou/app/entry_overrides.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_bar.dart';
import 'package:konsou/app/quick_search_layer.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/library/quick_search.dart' show quickLimit;
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/components/skeleton_lines.dart';
import 'package:konsou/components/typed_count.dart';
import 'package:konsou/components/sweep_button.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/mal/request_gate.dart';

import '../support/fake_google.dart';
import '../support/render_png.dart' show loadAppFonts;
import '../support/semantics_spy.dart';
import '../support/semantics_tree.dart';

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
          Services(
            databases: databases,
            keys: const Keys(
              malClientId: 'mal',
              googleClientId: '',
              googleClientSecret: '',
            ),
            coversFolder: Directory('${folder.path}/covers'),
            client: client,
            tokenStore: MemoryTokenStore(),
            openBrowser: (_) async {},
            gate: RequestGate(gap: Duration.zero),
          ),
        ),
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
    tester.view.physicalSize = const Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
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

  testWidgets('shows nothing until it is opened', (tester) async {
    await pumpLayer(tester);
    expect(find.text('Type a title'), findsNothing);
  });

  testWidgets('opens on the recent entries with the footer', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    expect(find.text('Type a title'), findsOneWidget);
    expect(find.text('Recent'), findsOneWidget);
    expect(find.text('Frieren'), findsOneWidget);
    expect(find.text('Browse all'), findsNothing);
    expect(find.byType(SweepButton), findsOneWidget);
    expect(find.text('Screenshot'), findsOneWidget);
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

  testWidgets('the arrow keys move the highlight', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    expect(container.read(quickSearchProvider).focus, 0);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
    await tester.pump();
    expect(container.read(quickSearchProvider).focus, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
    await tester.pump();
    expect(container.read(quickSearchProvider).focus, 0);
  });

  testWidgets('the list ends at ten rows with nothing to load', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    expect(find.textContaining('Show'), findsNothing);
    expect(find.text('Frieren Extra 9'), findsNothing);
    expect(container.read(quickSearchProvider).rows, hasLength(quickLimit));
  });

  testWidgets('picking a status keeps the panel and the search open', (
    tester,
  ) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    await tester.tap(find.bySemanticsLabel('More').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Planned').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // as in the Library, the panel stays so the change shows in it
    expect(find.text('Open details'), findsOneWidget);
    expect(container.read(quickSearchProvider).open, isTrue);
  });

  testWidgets('Escape closes the panel first, then the search', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    await tester.tap(find.bySemanticsLabel('More').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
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
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    await tester.tap(find.bySemanticsLabel('More').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tapAt(const Offset(1050, 650));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsNothing);
    expect(container.read(quickSearchProvider).open, isTrue);
  });

  testWidgets('the keys return to the field after the panel closes', (
    tester,
  ) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    await tester.tap(find.bySemanticsLabel('More').first);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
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
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    await tester.sendKeyEvent(LogicalKeyboardKey.contextMenu);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsOneWidget);
  });

  testWidgets('a right click on a row opens its panel', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    final mouse = await tester.startGesture(
      tester.getCenter(find.text('Frieren')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Open details'), findsOneWidget);
  });

  testWidgets('a right click on a title not on the list opens the same panel', (
    tester,
  ) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    final mouse = await tester.startGesture(
      tester.getCenter(find.text('Frieren Recap')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // the panel of a title on the list, told it is not on it yet
    expect(find.text('Open details'), findsOneWidget);
    expect(find.text('Remove from list'), findsOneWidget);
    expect(find.text('Episode'), findsOneWidget);
    // picking a status adds the title; the panel stays up, now on the list
    await tester.tap(find.bySemanticsLabel('Watching').first);
    // the save runs on real files, so real time and frames take turns
    for (var i = 0; i < 30; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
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
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
    final mouse = await tester.startGesture(
      tester.getCenter(find.text('Frieren Recap')),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.bySemanticsLabel('Watching').first);
    Future<void> realTime() async {
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 100)),
        );
        await tester.pump();
      }
    }

    await realTime();
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.bySemanticsLabel('One episode more'));
      // the first press reads the entry from the file
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump();
    }
    String? shown() =>
        tester.widget<TypedCount>(find.byType(TypedCount)).count.done;
    expect(shown(), '3');
    // the presses rest, are saved, and the patch over them is let go
    await tester.pump(Timings.episodeSettle);
    await realTime();
    expect(container.read(entryOverridesProvider), isEmpty);
    expect(shown(), '3');
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a new word holds skeleton rows, not the old rows, until its '
      'answer is in', (tester) async {
    await pumpLayer(tester);
    await openIt(tester);
    await typeIt(tester, 'frieren');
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
