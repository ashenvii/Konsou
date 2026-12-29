import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/app/services.dart';
import 'package:konsou/components/touch_target.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/fold_franchises.dart';
import 'package:konsou/library/filter_presets.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_display.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/library_view.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:konsou/design/timings.dart';

import '../support/detail_rows.dart';
import '../support/library_rows.dart';
import '../support/test_services.dart';

void main() {
  late Directory folder;
  late Databases databases;
  late Services services;
  late ProviderContainer container;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('konsou_library_providers');
    databases = await openDatabases(folder);
    // no keys: no background work, only the databases and the streams
    services = buildServices(
      databases,
      folder,
      malClientId: '',
      client: http.Client(),
    );
    container = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(container.dispose);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  test('the rows are the folded entries, by the saved name', () async {
    await addEntry(databases, 'a', name: 'Alpha');
    await addEntry(databases, 'b', name: 'Bravo', status: 'completed');
    final rows = await container.read(libraryRowsProvider.future);
    expect([for (final row in rows) row.name]..sort(), ['Alpha', 'Bravo']);
  });

  test('an edit through the provider changes the record', () async {
    await addEntry(databases, 'a', name: 'Alpha');
    await container.read(entryEditsProvider).setStatus('a', EntryStatus.onHold);
    container.invalidate(libraryRowsProvider);
    final rows = await container.read(libraryRowsProvider.future);
    expect(rows.single.status, EntryStatus.onHold);
  });

  test('rows reload on their own when the background work saves', () async {
    await addEntry(databases, 'a', name: 'Alpha');
    final sub = container.listen(libraryRowsProvider, (_, _) {});
    addTearDown(sub.close);
    expect((await container.read(libraryRowsProvider.future)).length, 1);
    await addEntry(databases, 'b', name: 'Bravo');
    // the same signal the trickle sends after each title
    services.notifyDataChanged();
    await Future<void>.delayed(
      Timings.reloadGap + const Duration(milliseconds: 200),
    );
    expect((await container.read(libraryRowsProvider.future)).length, 2);
  });

  test('a search read during a reload has the edit in it', () async {
    await addEntry(databases, 'a', name: 'Alpha');
    final rows = container.listen(libraryRowsProvider, (_, _) {});
    addTearDown(rows.close);
    final search = container.listen(entrySearchProvider, (_, _) {});
    addTearDown(search.close);
    // the index follows rows that are in, not ones on their first load
    await container.read(libraryRowsProvider.future);
    await container.read(entrySearchProvider.future);
    await addEntry(databases, 'b', name: 'Bravo');
    container.invalidate(libraryRowsProvider);
    final read = await container.read(entrySearchProvider.future);
    expect(read.findEntries('bravo'), contains('b'));
  });

  test('a press on an entry the Library does not hold leaves its rows as '
      'they are', () async {
    await addEntry(databases, 'a', name: 'Alpha');
    final sub = container.listen(libraryShownRowsProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(libraryRowsProvider.future);
    await container.read(shownEntryProvider.future);
    final before = container.read(libraryShownRowsProvider);
    expect(before, isNotNull);
    container
        .read(shownEntryProvider.notifier)
        .press('elsewhere', EntryStatus.watching, 1);
    expect(identical(container.read(libraryShownRowsProvider), before), isTrue);
  });

  // the rows read, and then the map's first read failing
  Future<void> readRowsWithoutMap() async {
    final sub = container.listen(libraryShownRowsProvider, (_, _) {});
    addTearDown(sub.close);
    await container.read(libraryRowsProvider.future);
    await databases.record.customStatement(
      'ALTER TABLE entry RENAME TO entry_away',
    );
    expect((await container.read(shownEntryProvider.future)).read, isFalse);
  }

  test('a removal waiting on its toast is hidden from the rows though the '
      'map could not read the saved entries', () async {
    await addEntry(databases, 'a', name: 'Alpha');
    await addEntry(databases, 'b', name: 'Bravo');
    await readRowsWithoutMap();

    container.read(libraryRemovingProvider.notifier).hide(['a']);

    expect(
      [for (final row in container.read(libraryShownRowsProvider)!) row.name],
      ['Bravo'],
    );
  });

  test('a franchise stays when another season of it is removed', () async {
    for (final (id, status) in [('s1', 'completed'), ('s2', 'watching')]) {
      await addEntry(databases, id, name: id, status: status);
    }
    LibraryEntry season(String id, EntryStatus status) => LibraryEntry(
      entryId: id,
      name: id,
      status: status,
      episodesWatched: 0,
      addedAt: 0,
      changedAt: 0,
      franchiseId: 1,
    );
    final rows = foldFranchises([
      season('s1', EntryStatus.completed),
      season('s2', EntryStatus.watching),
    ]);
    final own = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(services),
        libraryRowsProvider.overrideWith((ref) => Future.value(rows)),
      ],
    );
    addTearDown(own.dispose);
    own.listen(libraryShownRowsProvider, (_, _) {});
    await own.read(libraryRowsProvider.future);
    await own.read(shownEntryProvider.future);
    final removing = own.read(libraryRemovingProvider.notifier)..hide(['s1']);
    expect(own.read(libraryShownRowsProvider)!.single.name, 's2');
    removing.hide(['s2']);
    expect(own.read(libraryShownRowsProvider), isEmpty);
  });

  test('a press shows on the rows though the map could not read the saved '
      'entries', () async {
    await addEntry(databases, 'a', name: 'Alpha');
    await readRowsWithoutMap();

    container
        .read(shownEntryProvider.notifier)
        .press('a', EntryStatus.watching, 5);

    expect(container.read(libraryShownRowsProvider)!.single.episodesWatched, 5);
  });

  test('the tab starts at All and keeps what is picked', () {
    expect(container.read(libraryTabChoiceProvider), LibraryTab.all);
    container
        .read(libraryTabChoiceProvider.notifier)
        .select(LibraryTab.planned);
    expect(container.read(libraryTabChoiceProvider), LibraryTab.planned);
  });

  test('the tab picked last is where the next run starts', () async {
    expect(await readLibraryTab(), LibraryTab.all);
    container
        .read(libraryTabChoiceProvider.notifier)
        .select(LibraryTab.watching);
    await pumpEventQueue();
    final next = ProviderContainer(
      overrides: [
        servicesProvider.overrideWithValue(services),
        savedLibraryTabProvider.overrideWithValue(await readLibraryTab()),
      ],
    );
    addTearDown(next.dispose);
    expect(next.read(libraryTabChoiceProvider), LibraryTab.watching);
  });

  test('a status keeps a sort of its own, and goes by the one of All until it '
      'has one', () async {
    final sorts = container.read(librarySortChoiceProvider.notifier);
    final tabs = container.read(libraryTabChoiceProvider.notifier);
    await container.read(librarySortChoiceProvider.future);
    const byName = (by: SortBy.name, descending: false);
    const byScore = (by: SortBy.malScore, descending: true);
    await sorts.pickSort(SortBy.name);
    tabs.select(LibraryTab.planned);
    expect(container.read(librarySortProvider), byName);
    await sorts.pickSort(SortBy.malScore);
    expect(container.read(librarySortProvider), byScore);
    tabs.select(LibraryTab.watching);
    expect(container.read(librarySortProvider), byName);
    tabs.select(LibraryTab.all);
    expect(container.read(librarySortProvider), byName);
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    expect(await fresh.read(librarySortChoiceProvider.future), {
      LibraryTab.all: byName,
      LibraryTab.planned: byScore,
    });
  });

  testWidgets(
    'an episode more is felt under a finger only',
    (tester) async {
      final felt = <Object?>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'HapticFeedback.vibrate') felt.add(call.arguments);
          return null;
        },
      );
      final step = container.read(entryActionsProvider).onStep!;
      step();
      expect(felt, TouchTarget.active ? hasLength(1) : isEmpty);
    },
    variant: TargetPlatformVariant(const {
      TargetPlatform.android,
      TargetPlatform.windows,
    }),
  );

  test('the sort is Recent until picked, then remembered', () async {
    expect(await container.read(librarySortChoiceProvider.future), isEmpty);
    final sorts = container.read(librarySortChoiceProvider.notifier);
    await sorts.pickSort(SortBy.malScore);
    await sorts.pickSort(SortBy.malScore);
    const lowestFirst = (by: SortBy.malScore, descending: false);
    expect(container.read(librarySortProvider), lowestFirst);
    // the Sort menu's two orders set the direction outright
    await sorts.pickOrder(first: true);
    expect(container.read(librarySortProvider), (
      by: SortBy.malScore,
      descending: true,
    ));
    await sorts.pickOrder(first: false);
    expect(container.read(librarySortProvider), lowestFirst);
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    expect(await fresh.read(librarySortChoiceProvider.future), {
      LibraryTab.all: lowestFirst,
    });
  });

  test('a caption flips its sort back and forth, never off', () async {
    final sorts = container.read(librarySortChoiceProvider.notifier);
    await container.read(librarySortChoiceProvider.future);
    await sorts.pickSort(SortBy.name);
    await sorts.pickSort(SortBy.name);
    expect(container.read(librarySortProvider), (
      by: SortBy.name,
      descending: true,
    ));
    await sorts.pickSort(SortBy.name);
    expect(container.read(librarySortProvider), (
      by: SortBy.name,
      descending: false,
    ));
  });

  test(
    'presets are added, renamed and removed, and kept between runs',
    () async {
      final presets = container.read(libraryPresetsProvider.notifier);
      expect(await container.read(libraryPresetsProvider.future), isEmpty);
      final movies = const LibraryFilter().toggle(FilterField.type, 'Movie');
      await presets.add('Movies', movies);
      await presets.add(
        'TV',
        const LibraryFilter().toggle(FilterField.type, 'TV'),
      );
      final first = container.read(libraryPresetsProvider).value!.first.id;
      await presets.rename(first, 'Films');
      final last = container.read(libraryPresetsProvider).value!.last.id;
      await presets.remove(last);
      final fresh = ProviderContainer(
        overrides: [servicesProvider.overrideWithValue(services)],
      );
      addTearDown(fresh.dispose);
      final saved = await fresh.read(libraryPresetsProvider.future);
      expect([for (final p in saved) p.name], ['Films']);
      expect(saved.single.filter, movies);
    },
  );

  test('a preset saved while the saved ones load keeps them', () async {
    final movies = const LibraryFilter().toggle(FilterField.type, 'Movie');
    SharedPreferences.setMockInitialValues({
      'library.presets': encodePresets([
        FilterPreset(id: 'a', name: 'Movies', filter: movies),
      ]),
    });
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    // asked for before it has read them
    await fresh
        .read(libraryPresetsProvider.notifier)
        .add('TV', const LibraryFilter().toggle(FilterField.type, 'TV'));
    final saved = fresh.read(libraryPresetsProvider).requireValue;
    expect([for (final preset in saved) preset.name], ['Movies', 'TV']);
  });

  test('applying a preset puts its filters in place of the ones on', () {
    final filters = container.read(libraryFilterChoiceProvider.notifier);
    filters.toggle(FilterField.genre, 'Drama');
    final movies = const LibraryFilter().toggle(FilterField.type, 'Movie');
    filters.apply(movies);
    expect(container.read(libraryFilterChoiceProvider), movies);
  });

  test('A to Z saved by the old sort menu reads as Name, A to Z', () async {
    SharedPreferences.setMockInitialValues({'library.sort': 'title'});
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    expect(await fresh.read(librarySortChoiceProvider.future), {
      LibraryTab.all: (by: SortBy.name, descending: false),
    });
  });

  test('the list Display starts as today and remembers each change', () async {
    final list = container.read(libraryListDisplayChoiceProvider.notifier);
    await container.read(libraryListDisplayChoiceProvider.future);
    await list.toggle(TitleProperty.year);
    await list.setRowHeight(RowHeight.tall);
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    final saved = await fresh.read(libraryListDisplayChoiceProvider.future);
    expect(saved.shows(TitleProperty.year), isTrue);
    expect(saved.shows(TitleProperty.status), isTrue);
    expect(saved.rowHeight, RowHeight.tall);
  });

  test('a saved count past Across\'s ends reads as Auto', () async {
    SharedPreferences.setMockInitialValues({'library.grid.perRow': 20});
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    final saved = await fresh.read(
      libraryGridDisplayChoiceProvider(wide: false).future,
    );
    expect(saved.perRow, equals(null));
  });

  test('the grid Display remembers its properties and count', () async {
    final grid = container.read(
      libraryGridDisplayChoiceProvider(wide: false).notifier,
    );
    await container.read(libraryGridDisplayChoiceProvider(wide: false).future);
    await grid.toggle(TitleProperty.malScore);
    await grid.setAuto(false);
    await grid.setCount(5);
    ProviderContainer reopen() {
      final fresh = ProviderContainer(
        overrides: [servicesProvider.overrideWithValue(services)],
      );
      addTearDown(fresh.dispose);
      return fresh;
    }

    var saved = await reopen().read(
      libraryGridDisplayChoiceProvider(wide: false).future,
    );
    expect(saved.shows(TitleProperty.malScore), isTrue);
    expect(saved.perRow, 5);
    await grid.setAuto(true);
    saved = await reopen().read(
      libraryGridDisplayChoiceProvider(wide: false).future,
    );
    expect(saved.perRow, equals(null));
    // Auto keeps the slider's count
    expect(saved.count, 5);
  });

  test('a count first set under Auto leaves Auto on', () async {
    final grid = container.read(
      libraryGridDisplayChoiceProvider(wide: false).notifier,
    );
    await container.read(libraryGridDisplayChoiceProvider(wide: false).future);
    await grid.setCount(6);
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    final saved = await fresh.read(
      libraryGridDisplayChoiceProvider(wide: false).future,
    );
    expect(saved.auto, isTrue);
    expect(saved.count, 6);
  });

  test('a count saved before Auto had its own key reads as Auto off', () async {
    SharedPreferences.setMockInitialValues({'library.grid.perRow': 4});
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    final saved = await fresh.read(
      libraryGridDisplayChoiceProvider(wide: false).future,
    );
    expect(saved.perRow, 4);
  });

  test('Cards and Wide keep their own Display', () async {
    final wide = libraryGridDisplayChoiceProvider(wide: true);
    final cards = libraryGridDisplayChoiceProvider(wide: false);
    await container.read(wide.future);
    await container.read(wide.notifier).toggle(TitleProperty.year);
    await container.read(wide.notifier).setCount(1);
    await container.read(wide.notifier).setAuto(false);
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    final saved = await fresh.read(wide.future);
    expect(saved.wide, isTrue);
    expect(saved.shows(TitleProperty.year), isFalse);
    expect(saved.perRow, 1);
    expect((await fresh.read(cards.future)).isDefault, isTrue);
  });

  test('the layout is grid until picked, then remembered', () async {
    expect(
      await container.read(libraryLayoutChoiceProvider.future),
      LibraryLayout.grid,
    );
    await container
        .read(libraryLayoutChoiceProvider.notifier)
        .select(LibraryLayout.list);
    final fresh = ProviderContainer(
      overrides: [servicesProvider.overrideWithValue(services)],
    );
    addTearDown(fresh.dispose);
    expect(
      await fresh.read(libraryLayoutChoiceProvider.future),
      LibraryLayout.list,
    );
  });

  test(
    'a panel leaving takes the grey away at once and the hold once gone',
    () {
      final panels = container.read(libraryPanelOpenProvider.notifier);
      PanelCount count() => container.read(libraryPanelOpenProvider);
      panels.opened();
      expect(count(), (up: 1, leaving: 0));
      panels.leave();
      expect(count(), (up: 1, leaving: 1));
      // turned back before it was gone
      panels.leave(leaving: false);
      expect(count(), (up: 1, leaving: 0));
      panels.leave();
      panels.closed(wasLeaving: true);
      expect(count(), (up: 0, leaving: 0));
    },
  );

  test('a removal waiting on its toast is held until its rows are gone', () {
    LibraryRow row(String id) => buildRow(id);
    final removing = container.read(libraryRemovingProvider.notifier);
    Set<String> hidden() => container.read(libraryRemovingProvider);
    final rows = [row('a'), row('b')];
    removing.hide(['a']);
    expect(hidden(), {'a'});
    // still on the list: still hidden
    removing.settle(rows);
    expect(hidden(), {'a'});
    // gone from the list: let go
    removing.settle([row('b')]);
    expect(hidden(), isEmpty);
    removing.hide(['b']);
    removing.show(['b']);
    expect(hidden(), isEmpty);
  });
}
