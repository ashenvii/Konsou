import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/library_providers.dart';
import 'package:konsou/app/providers.dart';
import 'package:konsou/app/quick_search_providers.dart';
import 'package:konsou/app/shown_entries.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/design/timings.dart';
import 'package:konsou/import/import_old_list.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_copies.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_view.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/sync/local_record.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/detail_rows.dart';
import '../support/library_rows.dart';
import '../support/test_list.dart';
import '../support/test_services.dart';

/// Saves that always fail.
class _FailingEdits extends EntryEdits {
  _FailingEdits(Databases databases) : super(databases: databases);

  @override
  Future<EditResult> setEpisodes(String entryId, int count) =>
      throw StateError('disk full');

  @override
  Future<void> setScore(String entryId, int? score) =>
      throw StateError('disk full');

  @override
  Future<EntryCopies> copyEntries(
    List<String> entryIds, {
    bool whole = false,
  }) => throw StateError('disk full');
}

/// A first count save that waits for [release] and goes through, and a
/// second that fails.
class _SecondFailingEdits extends EntryEdits {
  _SecondFailingEdits(Databases databases) : super(databases: databases);

  final release = Completer<void>();
  var calls = 0;

  @override
  Future<EditResult> setEpisodes(String entryId, int count) async {
    if (++calls > 1) throw StateError('disk full');
    await release.future;
    return super.setEpisodes(entryId, count);
  }
}

/// A count save that waits for [fail] and then fails.
class _SlowFailingEdits extends EntryEdits {
  _SlowFailingEdits(Databases databases) : super(databases: databases);

  final fail = Completer<void>();
  var calls = 0;

  @override
  Future<EditResult> setEpisodes(String entryId, int count) async {
    calls++;
    await fail.future;
    throw StateError('disk full');
  }
}

void main() {
  late Directory folder;
  late Databases databases;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    folder = Directory.systemTemp.createTempSync('konsou_shown_entries');
    databases = await openDatabases(folder);
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  ProviderContainer buildContainer({EntryEdits? edits}) {
    final container = ProviderContainer(
      // a failed build is not tried again on its own
      retry: (_, _) => null,
      overrides: [
        servicesProvider.overrideWithValue(
          buildOfflineServices(databases, folder),
        ),
        if (edits != null) entryEditsProvider.overrideWithValue(edits),
      ],
    );
    addTearDown(container.dispose);
    return container;
  }

  ShownEntry mapOf(ProviderContainer container) =>
      container.read(shownEntryProvider.notifier);

  ShownValues? entryIn(ProviderContainer container, String entryId) =>
      container.read(shownEntryProvider).value?.findEntry(entryId);

  Future<Entry> readEntry(String entryId) => (databases.record.select(
    databases.record.entry,
  )..where((row) => row.entryId.equals(entryId))).getSingle();

  Future<void> writeEpisodes(String entryId, int count) =>
      (databases.record.update(databases.record.entry)
            ..where((row) => row.entryId.equals(entryId)))
          .write(EntryCompanion(episodesWatched: Value(count)));

  // the next write to the entry table, heard after the map hears it, so the
  // map's read has begun by then
  Future<void> heardNext() => databases.record
      .tableUpdates(TableUpdateQuery.onTable(databases.record.entry))
      .first;

  // two presses on e1, the second while the first one's save waits on
  // [release]
  Future<void> pressTwiceWhileSaving(
    ProviderContainer container,
    int Function() calls,
    Completer<void> release,
  ) async {
    final actions = container.read(entryActionsProvider);
    final first = actions.stepEpisodes('e1', 1);
    await until(() => calls() == 1);
    final second = actions.stepEpisodes('e1', 1);
    await until(() => entryIn(container, 'e1')?.episodes == 5);
    release.complete();
    await Future.wait([first, second]);
  }

  test('each entry shows its saved status, count and score, found by entry '
      'and by MAL title', () async {
    await addEntry(databases, 'e1', malId: 1, watched: 3, score: 7);
    await addEntry(databases, 'e2', status: 'plan_to_watch');
    final container = buildContainer();

    final shown = await container.read(shownEntryProvider.future);

    expect(shown.findEntry('e1'), (
      entryId: 'e1',
      status: EntryStatus.watching,
      episodes: 3,
      score: 7,
    ));
    expect(shown.findTitle(1)?.entryId, 'e1');
    expect(shown.findEntry('e2')?.status, EntryStatus.planned);
    expect(shown.findEntry('gone'), isNull);
    expect(shown.findTitle(2), isNull);
  });

  test('a press lies over the saved values until its save writes them '
      'through, and is gone after', () async {
    await addEntry(databases, 'e1', malId: 1, watched: 3);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final map = mapOf(container);

    final serial = map.press('e1', EntryStatus.watching, 4);
    final scored = map.pressScore('e1', 9);
    expect(entryIn(container, 'e1')?.episodes, 4);
    expect(entryIn(container, 'e1')?.score, 9);

    await writeEpisodes('e1', 4);
    map.write(
      (await readEntry('e1')).copyWith(score: const Value(9)),
      serial: serial,
    );
    map.write(
      (await readEntry('e1')).copyWith(score: const Value(9)),
      serial: scored,
    );
    expect(entryIn(container, 'e1')?.episodes, 4);

    // the press is gone: a later write from outside shows
    await writeEpisodes('e1', 8);
    await until(() => entryIn(container, 'e1')?.episodes == 8);
    expect(entryIn(container, 'e1')?.score, isNull);
  });

  test('the write of an older press leaves a newer press shown', () async {
    await addEntry(databases, 'e1', watched: 3);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final map = mapOf(container);

    final first = map.press('e1', EntryStatus.watching, 4);
    map.press('e1', EntryStatus.watching, 5);
    await writeEpisodes('e1', 4);
    map.write(await readEntry('e1'), serial: first);
    expect(entryIn(container, 'e1')?.episodes, 5);

    map.drop('e1', first);
    expect(entryIn(container, 'e1')?.episodes, 5);
  });

  test('a dropped press goes back to the saved values', () async {
    await addEntry(databases, 'e1', watched: 3);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final map = mapOf(container);

    final serial = map.press('e1', EntryStatus.completed, 12);
    map.drop('e1', serial);
    expect(entryIn(container, 'e1')?.status, EntryStatus.watching);
    expect(entryIn(container, 'e1')?.episodes, 3);
  });

  test('a write-through of an entry just added finds it by its MAL title '
      'at once', () async {
    await addEntry(databases, 'e1', malId: 1);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final added = (await readEntry('e1')).copyWith(entryId: 'e9');

    mapOf(container).write(added, malId: 9);

    expect(
      container.read(shownEntryProvider).value?.findTitle(9)?.entryId,
      'e9',
    );
  });

  test('writes the app did not make come in through table updates', () async {
    await addEntry(databases, 'e1', malId: 1, watched: 3);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);

    await writeEpisodes('e1', 6);
    await until(() => entryIn(container, 'e1')?.episodes == 6);

    await addEntry(databases, 'e2', malId: 2);
    await until(() => entryIn(container, 'e2') != null);
    expect(
      container.read(shownEntryProvider).value?.findTitle(2)?.entryId,
      'e2',
    );
  });

  test(
    'a read that works after a first one failed brings the map in',
    () async {
      await addEntry(databases, 'e1', watched: 3);
      final record = databases.record;
      await record.customStatement('ALTER TABLE entry RENAME TO entry_away');
      final container = buildContainer();
      final listener = container.listen(shownEntryProvider, (_, _) {});
      addTearDown(listener.close);
      expect((await container.read(shownEntryProvider.future)).read, isFalse);

      await record.customStatement('ALTER TABLE entry_away RENAME TO entry');
      await writeEpisodes('e1', 4);

      await until(() => entryIn(container, 'e1')?.episodes == 4);
    },
  );

  test('a first read that fails leaves the map up: no saved entry is in, but '
      'removals and entries written through since are', () async {
    await addEntry(databases, 'e1', malId: 1);
    await addEntry(databases, 'e2', malId: 2);
    final e2 = await readEntry('e2');
    final record = databases.record;
    await record.customStatement('ALTER TABLE entry RENAME TO entry_away');
    final container = buildContainer();

    final map = await container.read(shownEntryProvider.future);
    expect(map.read, isFalse);
    expect(map.findEntry('e1'), isNull);

    container.read(libraryRemovingProvider.notifier).hide(['e1']);
    mapOf(container).write(e2, malId: 2);
    final now = container.read(shownEntryProvider).value!;
    expect(now.removed, {'e1'});
    expect(now.findTitle(2)?.entryId, 'e2');
  });

  test('until the saved entries are in, a screen\'s own copy stands in, a '
      'press over it and a removal taking it off', () async {
    await addEntry(databases, 'e1', malId: 1, watched: 3);
    await addEntry(databases, 'e2', malId: 2);
    final e1 = await readEntry('e1');
    final e2 = await readEntry('e2');
    final record = databases.record;
    await record.customStatement('ALTER TABLE entry RENAME TO entry_away');
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    const own = (
      entryId: 'e1',
      status: EntryStatus.watching,
      episodes: 3,
      score: 7,
    );
    ShownValues? shown() =>
        container.read(shownEntryProvider).value?.findTitle(1, own: own);
    expect(shown(), own);

    mapOf(container).press('e1', EntryStatus.watching, 4);
    expect(shown()?.episodes, 4);
    expect(shown()?.score, 7);
    // a Quick search row hands its entry as its copy
    final entry = buildRow('e1', episodesWatched: 3, score: 7).current;
    final row = QuickRow(
      name: 'One',
      line: '',
      entryId: 'e1',
      status: entry.status,
      entry: entry,
    );
    expect(
      findShownRow(container.read(shownEntryProvider).value, row)?.episodes,
      4,
    );

    // a save before any read writes e1 through with no title known: the
    // copy still places it
    mapOf(container).write(e1.copyWith(score: const Value(9)));
    expect(shown()?.score, 9);

    container.read(libraryRemovingProvider.notifier).hide(['e1']);
    expect(shown(), isNull);

    // an entry written through is under its own title, whatever a copy says
    mapOf(container).write(e2, malId: 2);
    final copyOfE2 = (
      entryId: 'e2',
      status: EntryStatus.watching,
      episodes: 0,
      score: null,
    );
    expect(
      container.read(shownEntryProvider).value?.findTitle(3, own: copyOfE2),
      isNull,
    );

    // removed for good: no copy brings it back
    mapOf(container).forget(['e1']);
    container.read(libraryRemovingProvider.notifier).show(['e1']);
    expect(shown(), isNull);
  });

  test('once the saved entries are in, a screen\'s own copy of an entry '
      'not on the list counts for nothing', () async {
    final container = buildContainer();
    final map = await container.read(shownEntryProvider.future);
    expect(map.read, isTrue);
    const own = (
      entryId: 'e1',
      status: EntryStatus.watching,
      episodes: 3,
      score: null,
    );
    expect(map.findEntry('e1', own: own), isNull);
    expect(map.findTitle(1, own: own), isNull);
  });

  test(
    'a screen\'s own copy never puts an entry under a title it has left',
    () async {
      await addEntry(databases, 'e1', malId: 1);
      // unlinked: on no title now
      await addEntry(databases, 'e2');
      final container = buildContainer();
      final map = await container.read(shownEntryProvider.future);
      // the page still holds e1 as title 2's, as it was before a relink
      const own = (
        entryId: 'e1',
        status: EntryStatus.watching,
        episodes: 0,
        score: null,
      );
      expect(map.findTitle(2, own: own), isNull);

      expect(
        map.findTitle(
          2,
          own: (
            entryId: 'e2',
            status: EntryStatus.watching,
            episodes: 0,
            score: null,
          ),
        ),
        isNull,
      );
    },
  );

  test(
    'a first read that fails is tried again on its own until it lands',
    () async {
      await addEntry(databases, 'e1', malId: 1);
      final record = databases.record;
      await record.customStatement('ALTER TABLE entry RENAME TO entry_away');
      final container = buildContainer();
      final listener = container.listen(shownEntryProvider, (_, _) {});
      addTearDown(listener.close);
      await container.read(shownEntryProvider.future);
      // the first try again fails too
      await Future<void>.delayed(Timings.entriesReadRetry * 2);

      // nothing is written, so no table update calls for a read
      await record.customStatement('ALTER TABLE entry_away RENAME TO entry');

      await until(() => container.read(shownEntryProvider).value?.read == true);
      expect(entryIn(container, 'e1'), isNotNull);
    },
  );

  test('the Undo of an add takes its entry off at once', () async {
    await addTitle(databases, 1, '2020-01-01');
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    await container
        .read(entryActionsProvider)
        .add(
          const EarlierTitle(malId: 1, name: 'One', isExtra: false),
          EntryStatus.watching,
        );
    ShownValues? one() =>
        container.read(shownEntryProvider).value?.findTitle(1);
    expect(one(), isNotNull);

    await container.read(entryActionsProvider).undoLast();

    expect(one(), isNull);
  });

  test('a merge from sync comes in', () async {
    await addEntry(databases, 'e1', watched: 3);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final merged = await readLocalRecord(databases.record);
    merged.entries.single['episodes_watched'] = 6;

    await writeLocalRecord(databases.record, merged);

    await until(() => entryIn(container, 'e1')?.episodes == 6);
  });

  test(
    'a write-through older than a save from elsewhere gives way to it',
    () async {
      await addEntry(databases, 'e1', watched: 3);
      final container = buildContainer();
      await container.read(shownEntryProvider.future);
      final heard = heardNext();
      // a save of ours read the entry at 4; sync then saved 6 before its
      // write-through
      final ours = (await readEntry('e1')).copyWith(episodesWatched: 4);

      await writeEpisodes('e1', 6);
      await heard;
      mapOf(container).write(ours);

      await until(() => entryIn(container, 'e1')?.episodes == 6);
    },
  );

  test('a title on two entries is found as the one edited last', () async {
    await addEntry(databases, 'e1', malId: 3, changedAt: 1);
    await addEntry(databases, 'e2', malId: 3, changedAt: 5);
    final container = buildContainer();

    final shown = await container.read(shownEntryProvider.future);
    expect(shown.findTitle(3)?.entryId, 'e2');

    // a write that changed nothing keeps its place
    mapOf(container).write(await readEntry('e1'));
    expect(
      container.read(shownEntryProvider).value?.findTitle(3)?.entryId,
      'e2',
    );

    mapOf(container)
        .write((await readEntry('e1')).copyWith(updatedAt: const Value(9)));
    expect(
      container.read(shownEntryProvider).value?.findTitle(3)?.entryId,
      'e1',
    );
  });

  test('a title on two entries is found as the other while the one edited '
      'last waits on its removal', () async {
    await addEntry(databases, 'e1', malId: 3, changedAt: 1);
    await addEntry(databases, 'e2', malId: 3, changedAt: 5);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);

    container.read(libraryRemovingProvider.notifier).hide(['e2']);
    expect(
      container.read(shownEntryProvider).value?.findTitle(3)?.entryId,
      'e1',
    );

    mapOf(container).forget(['e2']);
    expect(
      container.read(shownEntryProvider).value?.findTitle(3)?.entryId,
      'e1',
    );
  });

  test('a rebuild keeps the presses not saved yet', () async {
    await addEntry(databases, 'e1', watched: 3);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);

    mapOf(container).press('e1', EntryStatus.watching, 4);
    container.invalidate(shownEntryProvider);
    await container.read(shownEntryProvider.future);

    expect(entryIn(container, 'e1')?.episodes, 4);
  });

  test('a rebuild while a read runs still reads every entry', () async {
    await addEntry(databases, 'e1', watched: 3);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final heard = heardNext();

    await writeEpisodes('e1', 5);
    await heard;
    container.invalidate(shownEntryProvider);
    final shown = await container.read(shownEntryProvider.future);

    expect(shown.findEntry('e1')?.episodes, 5);
  });

  test('an entry whose removal waits on its toast is absent, and back when '
      'the removal is taken back', () async {
    await addEntry(databases, 'e1', malId: 1);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final removing = container.read(libraryRemovingProvider.notifier);

    removing.hide(['e1']);
    expect(entryIn(container, 'e1'), isNull);
    expect(container.read(shownEntryProvider).value?.findTitle(1), isNull);
    expect(container.read(shownEntryProvider).value?.removed, {'e1'});

    removing.show(['e1']);
    expect(entryIn(container, 'e1')?.status, EntryStatus.watching);
    expect(container.read(shownEntryProvider).value?.removed, isEmpty);
  });

  // entry e1 of title 1, read into the map and then removed for good; the
  // Library's reload lets go of it before the map's own read lands
  Future<ProviderContainer> removeForGood() async {
    await addEntry(databases, 'e1', malId: 1);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final actions = container.read(entryActionsProvider);
    await actions.removeWithUndo(['e1']);
    await actions.finishRemovals();
    container.read(libraryRemovingProvider.notifier).show(['e1']);
    return container;
  }

  test('an entry removed for good is gone as its removal finishes, never '
      'back for a moment', () async {
    final container = await removeForGood();

    expect(entryIn(container, 'e1'), isNull);
    expect(container.read(shownEntryProvider).value?.findTitle(1), isNull);
    expect(container.read(shownEntryProvider).value?.removed, {'e1'});
  });

  test('an entry removed for good and saved again, as a new import or sync '
      'can, is back', () async {
    final container = await removeForGood();

    await addEntry(databases, 'e1', malId: 1);
    await until(() => entryIn(container, 'e1') != null);
    expect(container.read(shownEntryProvider).value?.removed, isEmpty);
  });

  test('an entry kept by Undo is back at once, though the Library has not '
      'read it yet', () async {
    await addEntry(databases, 'e1', malId: 1);
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    final actions = container.read(entryActionsProvider);

    await actions.removeWithUndo(['e1']);
    await container.read(toastHostProvider).shown!.undo!();

    expect(entryIn(container, 'e1')?.status, EntryStatus.watching);
  });

  group('through the entry actions', () {
    // with the Library on screen, its rows and its kept ones followed
    Future<ProviderContainer> buildListening() async {
      final container = buildContainer();
      container
        ..listen(libraryShownRowsProvider, (_, _) {})
        ..listen(libraryKeptProvider, (_, _) {});
      await container.read(libraryRowsProvider.future);
      await container.read(shownEntryProvider.future);
      return container;
    }

    test('Undo keeps a row in view where it is, and brings none into a tab '
        'it does not belong to', () async {
      await addEntry(databases, 'e1', watched: 3);
      final container = await buildListening();
      final actions = container.read(entryActionsProvider);
      final tab = container.read(libraryTabChoiceProvider.notifier);
      Set<String> kept() => container.read(libraryKeptProvider);

      await actions.setStatus('e1', EntryStatus.onHold);
      tab.select(LibraryTab.dropped);
      await actions.undoLast();
      expect(kept(), isEmpty);
      expect(container.read(libraryLitProvider)?.entryIds, {'e1'});

      tab.select(LibraryTab.watching);
      await actions.redoLast();
      expect(kept(), {'e1'});
      expect(entryIn(container, 'e1')?.status, EntryStatus.onHold);
    });

    test('Undo brings no row past a filter it does not pass', () async {
      await addEntry(databases, 'e1', watched: 3, score: 7);
      final container = await buildListening();
      final actions = container.read(entryActionsProvider);
      container
          .read(libraryFilterChoiceProvider.notifier)
          .setRange(FilterField.yourScore, const FilterRange(unrated: true));

      await actions.setStatus('e1', EntryStatus.onHold);
      await actions.undoLast();
      expect(container.read(libraryKeptProvider), isEmpty);

      container.read(libraryFilterChoiceProvider.notifier).clearAll();
      await actions.redoLast();
      expect(container.read(libraryKeptProvider), {'e1'});
    });

    test('a press shows at once, and its save writes it through', () async {
      await addEntry(databases, 'e1', watched: 3);
      final container = buildContainer();
      await container.read(shownEntryProvider.future);
      final actions = container.read(entryActionsProvider);

      final saved = actions.stepEpisodes('e1', 1);
      await until(() => entryIn(container, 'e1')?.episodes == 4);
      expect((await readEntry('e1')).episodesWatched, 3);

      await saved;
      expect(entryIn(container, 'e1')?.episodes, 4);
      // the press is gone once written through
      await writeEpisodes('e1', 9);
      await until(() => entryIn(container, 'e1')?.episodes == 9);
    });

    test('a status shows at once and is written through', () async {
      await addEntry(databases, 'e1', watched: 3);
      final container = buildContainer();
      await container.read(shownEntryProvider.future);

      final saved = container
          .read(entryActionsProvider)
          .setStatus('e1', EntryStatus.onHold);
      await until(() => entryIn(container, 'e1')?.status == EntryStatus.onHold);
      await saved;
      expect(entryIn(container, 'e1')?.status, EntryStatus.onHold);
    });

    test('a score shows in the same step and is written through', () async {
      await addEntry(databases, 'e1', score: 7);
      final container = buildContainer();
      await container.read(shownEntryProvider.future);

      final saved = container.read(entryActionsProvider).rate('e1', 9);
      expect(entryIn(container, 'e1')?.score, 9);
      await saved;
      expect((await readEntry('e1')).score, 9);
      expect(entryIn(container, 'e1')?.score, 9);
    });

    test('a title added is found by its MAL title once saved', () async {
      await addTitle(databases, 3, '2021-01-01');
      final container = buildContainer();
      await container.read(shownEntryProvider.future);

      await container
          .read(entryActionsProvider)
          .add(
            const EarlierTitle(malId: 3, name: 'Title 3', isExtra: false),
            EntryStatus.watching,
          );

      final added = container.read(shownEntryProvider).value?.findTitle(3);
      expect(added?.status, EntryStatus.watching);
    });

    test('a count that fails to save goes back and says so', () async {
      await addEntry(databases, 'e1', watched: 3);
      final container = buildContainer(edits: _FailingEdits(databases));
      await container.read(shownEntryProvider.future);

      final saved = container.read(entryActionsProvider).stepEpisodes('e1', 1);
      await until(() => entryIn(container, 'e1')?.episodes == 4);
      await saved;

      expect(entryIn(container, 'e1')?.episodes, 3);
      await until(
        () => container.read(toastHostProvider).shown?.text == saveFailedText,
      );
    });

    test('a press made while a failing save runs is taken back with it, '
        'not saved after', () async {
      await addEntry(databases, 'e1', watched: 3);
      final edits = _SlowFailingEdits(databases);
      final container = buildContainer(edits: edits);
      await container.read(shownEntryProvider.future);

      await pressTwiceWhileSaving(container, () => edits.calls, edits.fail);
      await Future<void>.delayed(Timings.episodeSettle * 2);

      expect(edits.calls, 1);
      expect(entryIn(container, 'e1')?.episodes, 3);
    });

    test('a score for an entry removed meanwhile saves nothing and leaves no '
        'press', () async {
      await addEntry(databases, 'e1', malId: 1, score: 7);
      final container = buildContainer();
      await container.read(shownEntryProvider.future);
      await (databases.record.delete(
        databases.record.entry,
      )..where((row) => row.entryId.equals('e1'))).go();

      await container.read(entryActionsProvider).rate('e1', 9);
      // back on the list, as sync might bring it: no score press lies over it
      await addEntry(databases, 'e1', malId: 1, score: 7);
      await until(() => entryIn(container, 'e1')?.score == 7);
    });

    test('a later save of a run that fails keeps the Undo of the one that '
        'went through', () async {
      await addEntry(databases, 'e1', watched: 3);
      final edits = _SecondFailingEdits(databases);
      final container = buildContainer(edits: edits);
      await container.read(shownEntryProvider.future);

      await pressTwiceWhileSaving(container, () => edits.calls, edits.release);
      await until(
        () => container.read(toastHostProvider).shown?.text == saveFailedText,
      );
      expect(entryIn(container, 'e1')?.episodes, 4);

      await container.read(toastHostProvider).shown!.undo!();
      expect((await readEntry('e1')).episodesWatched, 3);
    });

    test('Undo while a count is saved that then fails does nothing', () async {
      await addEntry(databases, 'e1', watched: 3);
      final container = buildContainer(edits: _FailingEdits(databases));
      await container.read(shownEntryProvider.future);

      final actions = container.read(entryActionsProvider);
      final step = actions.stepEpisodes('e1', 1);
      await actions.undoLast();
      await step;

      expect(entryIn(container, 'e1')?.episodes, 3);
      await until(
        () => container.read(toastHostProvider).shown?.text == saveFailedText,
      );
    });

    test(
      'a status whose save fails before the edit goes back and says so',
      () async {
        await addEntry(databases, 'e1', watched: 3);
        final container = buildContainer(edits: _FailingEdits(databases));
        await container.read(shownEntryProvider.future);

        await expectLater(
          container
              .read(entryActionsProvider)
              .setStatus('e1', EntryStatus.onHold),
          throwsStateError,
        );

        expect(entryIn(container, 'e1')?.status, EntryStatus.watching);
        await until(
          () => container.read(toastHostProvider).shown?.text == saveFailedText,
        );
      },
    );

    test(
      'a score that fails to save quietly says nothing: its caller does',
      () async {
        await addEntry(databases, 'e1', score: 7);
        final container = buildContainer(edits: _FailingEdits(databases));
        await container.read(shownEntryProvider.future);

        await expectLater(
          container
              .read(entryActionsProvider)
              .rate('e1', 9, quietFailure: true),
          throwsStateError,
        );
        await Future<void>.delayed(const Duration(milliseconds: 200));

        expect(entryIn(container, 'e1')?.score, 7);
        expect(container.read(toastHostProvider).shown, isNull);
      },
    );

    test('a score that fails to save goes back and says so', () async {
      await addEntry(databases, 'e1', score: 7);
      final container = buildContainer(edits: _FailingEdits(databases));
      await container.read(shownEntryProvider.future);

      await expectLater(
        container.read(entryActionsProvider).rate('e1', 9),
        throwsStateError,
      );

      expect(entryIn(container, 'e1')?.score, 7);
      await until(
        () => container.read(toastHostProvider).shown?.text == saveFailedText,
      );
    });
  });

  test('one read of the whole test list', () async {
    final container = buildContainer();
    await container.read(shownEntryProvider.future);
    // the import is heard, though it writes with raw statements
    await importOldDatabase(File(testListPath), databases);
    final linked = await databases.record
        .customSelect('SELECT provider_id FROM entry_reference LIMIT 1')
        .getSingle();
    await until(
      () =>
          container
              .read(shownEntryProvider)
              .value
              ?.findTitle(linked.read<int>('provider_id')) !=
          null,
    );
    container.invalidate(shownEntryProvider);

    final clock = Stopwatch()..start();
    await container.read(shownEntryProvider.future);
    final first = clock.elapsedMilliseconds;
    container.invalidate(shownEntryProvider);
    clock
      ..reset()
      ..start();
    await container.read(shownEntryProvider.future);
    // ignore: avoid_print
    print(
      'shown entries: first read $first ms, '
      'again ${clock.elapsedMilliseconds} ms',
    );
  }, skip: skipWithoutTestList);

  test(
    'a count turns over when something else than a press changed it',
    () async {
      await addEntry(databases, 'e1', malId: 1, watched: 3);
      await addEntry(databases, 'e2', malId: 2, watched: 3);
      final container = buildContainer();
      await container.read(shownEntryProvider.future);
      int turns(String id) =>
          container.read(shownEntryProvider).value!.countTurns(id);

      await container.read(entryActionsProvider).addEpisode('e1');
      await until(() => entryIn(container, 'e1')?.episodes == 4);
      // the read its save sets off is over once another write is in
      await writeEpisodes('e2', 9);
      await until(() => entryIn(container, 'e2')?.episodes == 9);
      expect(turns('e1'), 0);
      expect(turns('e2'), 1);

      // the number on screen is still the press's own
      final pressed = container.read(entryActionsProvider).addEpisode('e1');
      await until(() => entryIn(container, 'e1')?.episodes == 5);
      await writeEpisodes('e1', 7);
      await writeEpisodes('e2', 10);
      await until(() => entryIn(container, 'e2')?.episodes == 10);
      expect(turns('e1'), 0);
      expect(turns('e2'), 2);
      await pressed;
    },
  );
}
