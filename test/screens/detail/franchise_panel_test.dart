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
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/entry_overrides.dart';
import 'package:konsou/app/keys.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/components/typed_count.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/design/tokens.dart';
import 'package:konsou/detail/watch_order.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/load_library.dart';
import 'package:konsou/mal/request_gate.dart';
import 'package:konsou/screens/detail/franchise_section.dart';
import 'package:konsou/screens/library/quick_panel.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_google.dart';
import '../../support/render_png.dart' show loadAppFonts;

// five titles: 2 on the list, 3 the page's own title, 4 not on the list
Future<WatchOrder> _readOrder(Databases databases) async {
  final entries = await readEntriesOnPages(databases.record, [1, 2, 3, 4, 5]);
  return WatchOrder(
    [
      for (var id = 1; id <= 5; id++)
        WatchOrderRow(
          malId: id,
          name: 'Title $id',
          isExtra: false,
          isOpenTitle: id == 3,
          mediaType: 'tv',
          startDate: '${2000 + id}-01-01',
          episodes: 12,
          entryId: entries[id]?.entryId,
          status: entries[id]?.status,
          episodesWatched: entries[id]?.episodesWatched ?? 0,
          score: entries[id]?.score,
        ),
    ],
    {
      for (var id = 1; id < 5; id++) id: [id + 1],
    },
  );
}

void main() {
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;
  late List<int> opened;
  late List<String> unlinked;

  Future<void> addEntry(String entryId, int malId, String status) async {
    final record = databases.record;
    await record
        .into(record.entry)
        .insert(
          EntryCompanion.insert(
            entryId: entryId,
            status: status,
            addedAt: 1,
            progressChangedAt: 1,
            name: Value('Title $malId'),
          ),
        );
    await record
        .into(record.entryReference)
        .insert(
          EntryReferenceCompanion.insert(
            entryId: entryId,
            provider: 'mal',
            providerId: malId,
          ),
        );
  }

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    opened = [];
    unlinked = [];
    folder = Directory.systemTemp.createTempSync('konsou_franchise_panel');
    databases = await openDatabases(folder);
    await addEntry('e2', 2, 'watching');
    await addEntry('e3', 3, 'watching');
    final client = MockClient(
      (request) async => http.Response(
        jsonEncode({'id': 2, 'title': 'Title 2', 'num_episodes': 12}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      ),
    );
    container = ProviderContainer(
      overrides: [
        coverStoreProvider.overrideWithValue(null),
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
        // the list as the page reads it, from the file
        watchOrderProvider(3).overrideWith((ref) => _readOrder(databases)),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  // the databases are real files, so their reads need real time
  Future<void> realTime(WidgetTester tester, {int rounds = 30}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pump();
    }
  }

  Future<void> pumpSection(
    WidgetTester tester, {
    Size size = const Size(1000, 900),
  }) async {
    await loadAppFonts();
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(size: size),
            child: Overlay(
              initialEntries: [
                OverlayEntry(
                  builder: (_) => Consumer(
                    builder: (context, ref, _) {
                      final order = ref.watch(watchOrderProvider(3)).value;
                      return SingleChildScrollView(
                        child: order == null
                            ? const SizedBox.shrink()
                            : FranchiseSection(
                                order: order,
                                onOpen: (row) => opened.add(row.malId),
                                onWrongTitle: unlinked.add,
                              ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    await realTime(tester, rounds: 10);
  }

  Future<void> rightClick(WidgetTester tester, String name) async {
    final mouse = await tester.startGesture(
      tester.getCenter(find.text(name)),
      kind: PointerDeviceKind.mouse,
      buttons: kSecondaryMouseButton,
    );
    await mouse.up();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> closeAll(WidgetTester tester) async {
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 30));
  }

  testWidgets('a right click on a row opens the quick panel', (tester) async {
    await pumpSection(tester);
    await rightClick(tester, 'Title 2');
    expect(find.byType(QuickPanel), findsOneWidget);
    expect(find.text('Open details'), findsOneWidget);
    await closeAll(tester);
  });

  testWidgets('the panel opens under the row from the status well', (
    tester,
  ) async {
    await pumpSection(tester);
    await rightClick(tester, 'Title 2');
    final panel = tester.getRect(find.byType(QuickPanel));
    final row = tester.getRect(find.byKey(const ValueKey(2)).first);
    expect(panel.top, greaterThanOrEqualTo(row.bottom));
    // its right edge on the well's, at the row's padding
    expect(panel.right, row.right - Tokens.space4);
    await closeAll(tester);
  });

  testWidgets('the status well and a long press open the same panel', (
    tester,
  ) async {
    await pumpSection(tester);
    await tester.tap(
      find.descendant(
        of: find.byKey(const ValueKey(4)).first,
        matching: find.byType(StatusChip),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(QuickPanel), findsOneWidget);
    await closeAll(tester);
    await tester.longPress(find.text('Title 4'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(QuickPanel), findsOneWidget);
    await closeAll(tester);
  });

  testWidgets('the panel shows your score', (tester) async {
    await tester.runAsync(
      () =>
          (databases.record.update(databases.record.entry)
                ..where((row) => row.entryId.equals('e2')))
              .write(const EntryCompanion(score: Value(8))),
    );
    await pumpSection(tester);
    await rightClick(tester, 'Title 2');
    expect(tester.widget<QuickPanel>(find.byType(QuickPanel)).row.score, 8);
    await closeAll(tester);
  });

  testWidgets('on a phone the panel is a sheet along the foot', (tester) async {
    await pumpSection(tester, size: const Size(390, 800));
    await rightClick(tester, 'Title 2');
    final panel = tester.getRect(find.byType(QuickPanel));
    expect(panel.left, 0);
    expect(panel.width, 390);
    expect(panel.bottom, 800);
    await closeAll(tester);
  });

  testWidgets('Remove takes the row off the list at once, Undo brings it '
      'back', (tester) async {
    await pumpSection(tester);
    EntryStatus? shown() => tester
        .widget<StatusChip>(
          find.descendant(
            of: find.byKey(const ValueKey(3)).first,
            matching: find.byType(StatusChip),
          ),
        )
        .status;
    expect(shown(), EntryStatus.watching);
    await rightClick(tester, 'Title 3');
    await tester.tap(find.text('Remove from list'));
    await tester.pump();
    await realTime(tester, rounds: 5);
    expect(container.read(libraryRemovingProvider), {'e3'});
    expect(shown(), isNull);
    await tester.runAsync(
      () async => container.read(toastHostProvider).shown!.undo!(),
    );
    await tester.pump();
    expect(shown(), EntryStatus.watching);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('only the page\'s own title offers Wrong title', (tester) async {
    await pumpSection(tester);
    await rightClick(tester, 'Title 2');
    expect(find.text('Wrong title'), findsNothing);
    await closeAll(tester);
    await rightClick(tester, 'Title 3');
    await tester.tap(find.text('Wrong title'));
    await tester.pump();
    expect(unlinked, ['e3']);
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(QuickPanel), findsNothing);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a click opens the title, the page itself does nothing', (
    tester,
  ) async {
    await pumpSection(tester);
    await tester.tap(find.text('Title 4'));
    await tester.tap(find.text('Title 3'));
    await tester.pump();
    expect(opened, [4]);
  });

  testWidgets('the page\'s own title has no Open details', (tester) async {
    await pumpSection(tester);
    await rightClick(tester, 'Title 3');
    expect(find.byType(QuickPanel), findsOneWidget);
    expect(find.text('Open details'), findsNothing);
    await closeAll(tester);
  });

  testWidgets('Escape closes the panel and the keys go back to the row', (
    tester,
  ) async {
    await pumpSection(tester);
    // the row as the keys reach it
    final row = Focus.of(tester.element(find.text('Title 2')))..requestFocus();
    await tester.pump();
    await rightClick(tester, 'Title 2');
    expect(row.hasFocus, isFalse);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(QuickPanel), findsNothing);
    expect(row.hasPrimaryFocus, isTrue);
    await tester.pump(const Duration(seconds: 30));
  });

  testWidgets('a status picked for a title not on the list adds it', (
    tester,
  ) async {
    await pumpSection(tester);
    await rightClick(tester, 'Title 4');
    expect(find.byType(QuickPanel), findsOneWidget);
    await tester.tap(
      find.descendant(
        of: find.byType(QuickPanel),
        matching: find.bySemanticsLabel('Planned'),
      ),
    );
    await realTime(tester);
    final entries = await tester.runAsync(
      () => readEntriesOnPages(databases.record, [4]),
    );
    expect(entries![4]?.status, EntryStatus.planned);
    await closeAll(tester);
  });

  testWidgets('episodes added in the panel keep their count once saved', (
    tester,
  ) async {
    await pumpSection(tester);
    await rightClick(tester, 'Title 2');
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
    await realTime(tester);
    expect(container.read(entryOverridesProvider), isEmpty);
    expect(shown(), '3');
    await closeAll(tester);
    // the panel's last reads finish before the file closes
    await realTime(tester, rounds: 10);
  });
}
