// Ticket 024: one shown entry for every list (DECISIONS "One shown entry for
// every list"). The five screens that show an entry are on screen together
// over real database files, the edits go through the real EntryActions, and
// what each screen shows is read after every frame.

import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide Column, isNull, isNotNull;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/search/entry_search.dart';
import 'package:konsou/app/detail_providers.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_layer.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/shortcuts.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/components/labelled_key.dart';
import 'package:konsou/components/status_chip.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/screens/detail/entry_controls.dart';
import 'package:konsou/screens/detail/franchise_section.dart';
import 'package:konsou/screens/detail/live_entry_controls.dart';
import 'package:konsou/screens/detail/recommendations_part.dart';
import 'package:konsou/screens/detail/strip_card.dart';
import 'package:konsou/screens/detail/your_score.dart';
import 'package:konsou/screens/library/library_list_row.dart';
import 'package:konsou/screens/library/library_row_menu.dart';
import 'package:konsou/screens/library/library_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/detail_rows.dart';
import '../support/pump_widget.dart';
import '../support/render_png.dart' show loadAppFonts;
import '../support/test_services.dart';

/// What one screen shows for an entry. [score] is null where the screen has
/// no score to show.
typedef Seen = ({EntryStatus status, int episodes, int? score});

/// The five screens, in the order they are read.
const screens = [
  'Library',
  'Quick search',
  'Franchise',
  'Entry bar',
  'Strip card',
];

/// A save that always fails, for the failed-save rule.
class FailingEdits extends EntryEdits {
  FailingEdits(Databases databases) : super(databases: databases);

  @override
  Future<EditResult> setEpisodes(String entryId, int count) =>
      throw StateError('disk full');
}

void main() {
  late Directory folder;
  late Databases databases;
  late ProviderContainer container;

  // what every screen showed, one map per frame
  late List<Map<String, Seen?>> frames;

  setUp(() async {
    SharedPreferences.setMockInitialValues({'library.layout': 'list'});
    frames = [];
    folder = Directory.systemTemp.createTempSync('konsou_shown_entry');
    databases = await openDatabases(folder);
    // title 1 recommends 2 and 3; 2 and 3 are one story; 2 is on the list
    // as Watching, 3 of 12 seen, scored 7; 3 is not on the list
    await addDetail(
      databases,
      1,
      jsonEncode({
        'id': 1,
        'title': 'Title 1',
        'media_type': 'tv',
        'start_date': '2018-01-01',
        'status': 'finished_airing',
        'num_episodes': 12,
        'related_anime': <Object>[],
        'recommendations': [
          for (final id in [2, 3])
            {
              'node': {'id': id, 'title': 'Title $id'},
              'num_recommendations': 5,
            },
        ],
      }),
    );
    await addTitle(
      databases,
      2,
      '2020-01-01',
      relations: [relate(3, 'sequel')],
    );
    await addTitle(
      databases,
      3,
      '2021-01-01',
      relations: [relate(2, 'prequel')],
    );
    await addEntry(databases, 'e2', malId: 2, watched: 3, score: 7);
    // picked before, so Quick search opens on its row
    await EntrySearch(databases).addPick((entryId: 'e2', malId: 2));
  });

  tearDown(() async {
    container.dispose();
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  ProviderContainer buildContainer({EntryEdits? edits}) => ProviderContainer(
    overrides: [
      // MAL off: nothing is fetched, so only the edits change what is shown
      servicesProvider.overrideWithValue(
        buildOfflineServices(databases, folder),
      ),
      coverStoreProvider.overrideWithValue(null),
      coverSavedProvider.overrideWith((ref) => const Stream.empty()),
      if (edits != null) entryEditsProvider.overrideWithValue(edits),
    ],
  );

  Finder under(Type screen, Finder finder) =>
      find.descendant(of: find.byType(screen), matching: finder);

  T? only<T extends Widget>(WidgetTester tester, Finder finder) {
    final found = tester.widgetList<T>(finder).toList();
    return found.isEmpty ? null : found.first;
  }

  // what each screen shows for the title [malId] (entry [entryId] once it is
  // on the list); null where it shows the title off the list or not at all
  Map<String, Seen?> read(WidgetTester tester, {int malId = 2}) {
    final library = only<LibraryListRow>(
      tester,
      under(
        LibraryScreen,
        find.byWidgetPredicate(
          (w) => w is LibraryListRow && w.row.malId == malId,
        ),
      ),
    );
    final search = only<LibraryRowMenu>(
      tester,
      under(
        QuickSearchLayer,
        find.byWidgetPredicate(
          (w) =>
              w is LibraryRowMenu &&
              w.row.malId == malId &&
              w.row.entryIds.isNotEmpty,
        ),
      ),
    );
    final franchiseRow = under(FranchiseSection, find.byKey(ValueKey(malId)));
    final franchiseStatus = franchiseRow.evaluate().isEmpty
        ? null
        : only<StatusChip>(
            tester,
            find.descendant(
              of: franchiseRow.first,
              matching: find.byType(StatusChip),
            ),
          )?.status;
    final franchise = only<LibraryRowMenu>(
      tester,
      under(
        FranchiseSection,
        find.byWidgetPredicate(
          (w) => w is LibraryRowMenu && w.row.malId == malId,
        ),
      ),
    );
    final bar = malId == 2
        ? only<EntryControls>(
            tester,
            under(LiveEntryControls, find.byType(EntryControls)),
          )
        : null;
    // the score key's label: the score, or Rate when there is none
    final barScore = only<LabelledKey>(
      tester,
      find.descendant(
        of: under(LiveEntryControls, find.byType(YourScore)),
        matching: find.byType(LabelledKey),
      ),
    );
    final strip = only<StripCard>(
      tester,
      under(
        RecommendationsPart,
        find.byWidgetPredicate((w) => w is StripCard && w.title.malId == malId),
      ),
    );
    return {
      'Library': library == null
          ? null
          : (
              status: library.row.status,
              episodes: library.row.episodesWatched,
              score: library.row.score,
            ),
      'Quick search': search == null
          ? null
          : (
              status: search.row.status,
              episodes: search.row.episodesWatched,
              score: search.row.score,
            ),
      'Franchise': franchiseStatus == null || franchise == null
          ? null
          : (
              status: franchiseStatus,
              episodes: franchise.row.episodesWatched,
              score: franchise.row.score,
            ),
      'Entry bar': bar?.status == null
          ? null
          : (
              status: bar!.status!,
              episodes: bar.watched,
              score: int.tryParse(barScore?.label ?? ''),
            ),
      'Strip card': strip?.title.status == null
          ? null
          : (
              status: strip!.title.status!,
              episodes: strip.title.episodesWatched,
              // a strip card shows no score
              score: null,
            ),
    };
  }

  // one frame, after [time] of fake time, read on every screen
  Future<void> frame(
    WidgetTester tester, [
    Duration time = Duration.zero,
  ]) async {
    await tester.pump(time);
    frames.add(read(tester));
  }

  // the databases are real files: real time and frames take turns, every
  // frame read
  Future<void> realFrames(WidgetTester tester, {int rounds = 30}) async {
    for (var i = 0; i < rounds; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await frame(tester);
    }
  }

  // lets real time and frames take turns until [work] is done. Work started
  // here belongs to the test's own clock, so it is never awaited inside
  // runAsync, where that clock stands still
  Future<void> untilDone(WidgetTester tester, Future<Object?> work) async {
    var done = false;
    work.whenComplete(() => done = true).ignore();
    for (var i = 0; i < 200 && !done; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await frame(tester);
    }
    expect(done, isTrue, reason: 'the work never finished');
  }

  Future<void> pumpScreens(WidgetTester tester) async {
    await loadAppFonts();
    await pumpInWindow(
      tester,
      container,
      const Size(1800, 1100),
      AppShortcuts(
        libraryOpen: false,
        child: TapRegionSurface(
          child: Overlay(
            initialEntries: [
              OverlayEntry(
                builder: (_) => Stack(
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 900,
                          child: LibraryScreen(onOpen: (_) {}),
                        ),
                        Expanded(child: _Detail()),
                      ],
                    ),
                    const QuickSearchLayer(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await realFrames(tester, rounds: 10);
    await untilDone(
      tester,
      container.read(quickSearchProvider.notifier).open(),
    );
    // the field and panel spring open
    await tester.pump(const Duration(seconds: 1));
    await realFrames(tester, rounds: 10);
    frames.clear();
    final start = read(tester);
    for (final screen in screens) {
      expect(start[screen], isNotNull, reason: '$screen shows the entry');
    }
  }

  // lets toasts and timers run out before the test ends
  Future<void> finish(WidgetTester tester) async {
    await tester.pump(const Duration(seconds: 30));
    await realFrames(tester, rounds: 5);
  }

  EntryActions actions() => container.read(entryActionsProvider);

  // every check a test missed, all told at its end, so one wrong screen does
  // not hide the checks after it
  final missed = <String>[];

  // notes each screen whose last frame does not show [want], at [step]
  void check(String step, bool Function(Seen? seen) want) {
    for (final screen in screens) {
      final seen = frames.last[screen];
      if (!want(seen)) missed.add('$step, $screen: $seen');
    }
  }

  // notes each screen with a score whose last frame does not show [score]
  void checkScore(String step, int score) {
    for (final screen in screens) {
      if (screen == 'Strip card') continue;
      final seen = frames.last[screen];
      if (seen?.score != score) missed.add('$step, $screen: $seen');
    }
  }

  // notes each screen that showed a value of higher [rank] and then went back
  // to a lower one
  void checkNeverBack(int Function(Seen seen) rank) {
    for (final screen in screens) {
      var best = -1;
      for (final (index, shown) in frames.indexed) {
        final seen = shown[screen];
        if (seen == null) continue;
        final now = rank(seen);
        if (now < best) {
          missed.add('went back, $screen in frame $index: $seen');
          break;
        }
        if (now > best) best = now;
      }
    }
  }

  testWidgets('episode presses show at once on every screen and never go '
      'back, through a save in flight and a write of the same count from '
      'outside', (tester) async {
    missed.clear();
    container = buildContainer();
    await pumpScreens(tester);

    Future<void> press() async {
      actions().stepEpisodes('e2', 1);
      // the first press of a run reads the entry from the file
      await realFrames(tester, rounds: 3);
    }

    await press();
    check('first press', (s) => s?.episodes == 4);
    await frame(tester, const Duration(milliseconds: 200));
    await press();
    check('second press', (s) => s?.episodes == 5);
    // the presses rest and the save starts; a third press lands while it runs
    await frame(tester, Timings.episodeSettle);
    await press();
    check('press during the save', (s) => s?.episodes == 6);
    await frame(tester, Timings.episodeSettle);
    await realFrames(tester);
    check('saved', (s) => s?.episodes == 6);
    // sync writes the same count again
    await tester.runAsync(
      () =>
          (databases.record.update(databases.record.entry)
                ..where((row) => row.entryId.equals('e2')))
              .write(const EntryCompanion(episodesWatched: Value(6))),
    );
    await realFrames(tester);
    check('after the same count from outside', (s) => s?.episodes == 6);
    checkNeverBack((s) => s.episodes);

    expect(missed, isEmpty);
    await finish(tester);
  });

  testWidgets('a status shows at once on every screen and never goes back', (
    tester,
  ) async {
    missed.clear();
    container = buildContainer();
    await pumpScreens(tester);

    actions().setStatus('e2', EntryStatus.onHold);
    await realFrames(tester, rounds: 3);
    check('set', (s) => s?.status == EntryStatus.onHold);
    await realFrames(tester);
    check('saved', (s) => s?.status == EntryStatus.onHold);
    checkNeverBack((s) => s.status == EntryStatus.onHold ? 1 : 0);

    expect(missed, isEmpty);
    await finish(tester);
  });

  testWidgets('your score shows at once on every screen that shows it and '
      'never goes back', (tester) async {
    missed.clear();
    container = buildContainer();
    await pumpScreens(tester);

    actions().rate('e2', 9);
    // one frame: a score is one click, shown before it is saved
    await frame(tester);
    checkScore('scored', 9);
    await realFrames(tester);
    checkScore('saved', 9);
    checkNeverBack((s) => s.score == 9 ? 1 : 0);

    expect(missed, isEmpty);
    await finish(tester);
  });

  testWidgets('a removal waiting on its toast is off every screen, and Undo '
      'brings it back on every screen', (tester) async {
    missed.clear();
    container = buildContainer();
    await pumpScreens(tester);

    await untilDone(tester, actions().removeWithUndo(['e2']));
    await realFrames(tester, rounds: 5);
    check('while the toast is up', (s) => s == null);

    await untilDone(tester, container.read(toastHostProvider).shown!.undo!());
    await realFrames(tester, rounds: 5);
    check(
      'after Undo',
      (s) => s?.status == EntryStatus.watching && s?.episodes == 3,
    );

    expect(missed, isEmpty);
    await finish(tester);
  });

  testWidgets('a title added shows on the screens that list it in the frame '
      'after its save, and a second Add makes no second entry', (tester) async {
    missed.clear();
    container = buildContainer();
    await pumpScreens(tester);
    const title = EarlierTitle(
      malId: 3,
      name: 'Title 3',
      isExtra: false,
      mediaType: 'tv',
      startDate: '2021-01-01',
      episodes: 12,
    );

    Future<int> entriesOfTitle3() async => (await tester.runAsync(
      () => (databases.record.select(
        databases.record.entryReference,
      )..where((row) => row.providerId.equals(3))).get(),
    ))!.length;

    // the add is saved once drift reports its write to the file; the add
    // itself goes on after that to its toast. Asking the file instead would
    // wait on the add's transaction, which waits on this test's frames
    var saved = false;
    final record = databases.record;
    final listener = record
        .tableUpdates(TableUpdateQuery.onTable(record.entryReference))
        .listen((_) => saved = true);
    addTearDown(listener.cancel);

    // two presses of Add, the second before the first is saved
    final first = actions().add(title, EntryStatus.watching);
    final second = actions().add(title, EntryStatus.watching);
    for (var i = 0; i < 200 && !saved; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await frame(tester);
    }
    expect(saved, isTrue, reason: 'the add was never saved');
    await tester.pump();
    // the Library, Quick search and the entry bar have no row for title 3
    // until they read their lists again (rows keep their place)
    final added = read(tester, malId: 3);
    for (final screen in ['Franchise', 'Strip card']) {
      if (added[screen]?.status != EntryStatus.watching) {
        missed.add('the frame after the add, $screen: ${added[screen]}');
      }
    }

    await untilDone(tester, Future.wait([first, second]));
    await realFrames(tester, rounds: 5);
    final settled = read(tester, malId: 3);
    for (final screen in ['Franchise', 'Strip card']) {
      if (settled[screen]?.status != EntryStatus.watching) {
        missed.add('after the reload, $screen: ${settled[screen]}');
      }
    }
    final entries = await entriesOfTitle3();
    if (entries != 1) missed.add('entries for title 3: $entries');

    expect(missed, isEmpty);
    await finish(tester);
  });

  testWidgets('every screen shows what the shown entry map shows, in the '
      'frame after', (tester) async {
    container = buildContainer();
    await pumpScreens(tester);
    await untilDone(tester, container.read(shownEntryProvider.future));
    final map = container.read(shownEntryProvider.notifier)
      ..press('e2', EntryStatus.onHold, 5);
    map.pressScore('e2', 9);

    await frame(tester);
    expect(frames.last['Entry bar'], (
      status: EntryStatus.onHold,
      episodes: 5,
      score: 9,
    ));
    expect(frames.last['Strip card'], (
      status: EntryStatus.onHold,
      episodes: 5,
      score: null,
    ));
    for (final screen in ['Library', 'Franchise', 'Quick search']) {
      expect(frames.last[screen], (
        status: EntryStatus.onHold,
        episodes: 5,
        score: 9,
      ), reason: screen);
    }
    // a cleared score shows Rate, not the saved 7
    map.pressScore('e2', null);
    await frame(tester);
    for (final screen in [
      'Library',
      'Entry bar',
      'Franchise',
      'Quick search',
    ]) {
      expect(frames.last[screen]?.score, isNull, reason: screen);
    }

    // a removal waiting on its toast takes the card and the rows off the
    // list, and its Undo puts them back
    const lists = ['Library', 'Strip card', 'Franchise', 'Quick search'];
    final removing = container.read(libraryRemovingProvider.notifier)
      ..hide(['e2']);
    await frame(tester);
    for (final screen in lists) {
      expect(frames.last[screen], isNull, reason: screen);
    }
    removing.show(['e2']);
    await frame(tester);
    for (final screen in lists) {
      expect(frames.last[screen]?.status, EntryStatus.onHold, reason: screen);
    }
    // removed for good: off the list before any reload
    map.forget(['e2']);
    await frame(tester);
    for (final screen in lists) {
      expect(frames.last[screen], isNull, reason: screen);
    }
    await finish(tester);
  });

  testWidgets('a save that fails goes back on every screen and says so', (
    tester,
  ) async {
    missed.clear();
    container = buildContainer(edits: FailingEdits(databases));
    await pumpScreens(tester);

    actions().stepEpisodes('e2', 1);
    await realFrames(tester, rounds: 3);
    check('pressed', (s) => s?.episodes == 4);
    await frame(tester, Timings.episodeSettle);
    await realFrames(tester, rounds: 10);
    check('rolled back', (s) => s?.episodes == 3);
    final toast = container.read(toastHostProvider).shown?.text;
    if (toast == null || !toast.contains("Couldn't save")) {
      missed.add('toast: $toast');
    }

    expect(missed, isEmpty);
    await finish(tester);
  });
}

/// The Detail page's three readers of an entry, each fed by its own real
/// provider as the page feeds it: the entry bar and Franchise of title 2,
/// and the recommendations of title 1.
class _Detail extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(detailPageProvider(2)).value;
    final order = ref.watch(watchOrderProvider(2)).value;
    final recommended = ref.watch(recommendedTitlesProvider(1)).value;
    // as LinkedDetail does (linked_detail.dart): an entry whose removal
    // waits on its toast is off the list on the bar
    final removing = ref.watch(libraryRemovingProvider);
    final entry = page?.entry;
    final shown = entry != null && !removing.contains(entry.entryId)
        ? entry
        : null;
    return SingleChildScrollView(
      child: Column(
        children: [
          if (page != null)
            LiveEntryControls(
              entry: shown,
              details: page.details,
              score: shown == null ? null : YourScore(entry: shown),
            ),
          if (order != null) FranchiseSection(order: order, onOpen: (_) {}),
          if (recommended != null)
            RecommendationsPart(titles: recommended, onOpen: (_) {}),
        ],
      ),
    );
  }
}
