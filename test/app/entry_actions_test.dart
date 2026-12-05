import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/details_database.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';

void main() {
  late Directory folder;
  late Databases databases;
  late EntryEdits edits;
  late EntryActions actions;
  late List<ToastMessage> shown;
  late List<ToastMessage> answered;
  late int edited;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_entry_actions');
    databases = await openDatabases(folder);
    edits = EntryEdits(databases: databases);
    shown = [];
    answered = [];
    edited = 0;
    actions = EntryActions(
      databases: databases,
      edits: edits,
      show: shown.add,
      answerReview: answered.add,
      onEdited: () => edited++,
      episodeSettle: const Duration(milliseconds: 20),
    );
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  Future<void> addTitle(
    int malId,
    String start, {
    String airing = 'finished_airing',
    List<(int, String)> relations = const [],
    String? entryId,
    String status = 'plan_to_watch',
    int watched = 0,
  }) async {
    final json = jsonEncode({
      'title': 'Title $malId',
      'media_type': 'tv',
      'start_date': start,
      'status': airing,
      'num_episodes': 12,
      'related_anime': [
        for (final (id, type) in relations)
          {
            'node': {'id': id},
            'relation_type': type,
          },
      ],
    });
    final details = databases.details;
    await details
        .into(details.detail)
        .insert(
          DetailCompanion.insert(
            provider: 'mal',
            providerId: malId,
            fetchedAt: 1,
            json: json,
          ),
        );
    if (entryId == null) return;
    final record = databases.record;
    await record
        .into(record.entry)
        .insert(
          EntryCompanion.insert(
            entryId: entryId,
            status: status,
            episodesWatched: Value(watched),
            addedAt: 1,
            progressChangedAt: 5,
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

  // S1 (1) and S2 (2) in a chain; S2 is on the list at 11 of 12 episodes
  Future<void> addPair({
    String s1Status = 'plan_to_watch',
    bool s1OnList = true,
  }) async {
    await addTitle(
      1,
      '2019-01-01',
      relations: [(2, 'sequel')],
      entryId: s1OnList ? 'e1' : null,
      status: s1Status,
    );
    await addTitle(
      2,
      '2020-01-01',
      relations: [(1, 'prequel')],
      entryId: 'e2',
      status: 'watching',
      watched: 11,
    );
  }

  Future<Entry> readEntry(String id) {
    final record = databases.record;
    return (record.select(
      record.entry,
    )..where((row) => row.entryId.equals(id))).getSingle();
  }

  test(
    'a mark shows the new status with Undo, and Undo puts it back',
    () async {
      await addTitle(5, '2020-01-01', entryId: 'e5');
      final result = await actions.setStatus('e5', EntryStatus.onHold);
      expect(result, EditResult.done);
      expect(shown.single.text, 'On hold');
      expect(shown.single.undo, isNotNull);
      await shown.single.undo!();
      expect((await readEntry('e5')).status, 'plan_to_watch');
    },
  );

  test('screens are told after an edit and again after its Undo', () async {
    await addTitle(5, '2020-01-01', entryId: 'e5');
    await actions.setStatus('e5', EntryStatus.onHold);
    final afterEdit = edited;
    expect(afterEdit, greaterThan(0));
    await shown.single.undo!();
    expect(edited, greaterThan(afterEdit));
  });

  test('a locked status shows the reason and changes nothing', () async {
    await addTitle(5, '2030-01-01', airing: 'not_yet_aired', entryId: 'e5');
    final result = await actions.setStatus('e5', EntryStatus.completed);
    expect(result, EditResult.notAiredYet);
    expect(shown.single.text, 'Not aired yet.');
    expect(shown.single.undo, isNull);
    expect((await readEntry('e5')).status, 'plan_to_watch');
  });

  test('an episode shows its number, with Undo', () async {
    await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
    await actions.addEpisode('e5');
    expect(shown.single.text, 'Episode 1');
    await shown.single.undo!();
    expect((await readEntry('e5')).episodesWatched, 0);
  });

  test('two quick presses of minus take two episodes off', () async {
    await addTitle(
      5,
      '2020-01-01',
      entryId: 'e5',
      status: 'watching',
      watched: 5,
    );
    await Future.wait([
      actions.removeEpisode('e5'),
      actions.removeEpisode('e5'),
    ]);
    expect((await readEntry('e5')).episodesWatched, 3);
  });

  test('two quick presses add two episodes and finish once', () async {
    await addTitle(
      5,
      '2020-01-01',
      entryId: 'e5',
      status: 'watching',
      watched: 10,
    );
    await Future.wait([actions.addEpisode('e5'), actions.addEpisode('e5')]);
    final entry = await readEntry('e5');
    expect(entry.episodesWatched, 12);
    expect(entry.status, 'completed');
    final record = databases.record;
    expect(await record.select(record.completion).get(), hasLength(1));
  });

  group('shown before it is saved', () {
    late List<String> looks;
    late EntryActions early;

    setUp(() {
      looks = [];
      early = EntryActions(
        databases: databases,
        edits: edits,
        show: shown.add,
        answerReview: answered.add,
        onEdited: () => edited++,
        pending: _Looks(looks),
        episodeSettle: const Duration(milliseconds: 50),
      );
    });

    test('each press shows at once and the save is one edit', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
      final done = [
        early.addEpisode('e5'),
        early.addEpisode('e5'),
        early.addEpisode('e5'),
      ];
      // nothing is saved yet, but the screens have each count
      await Future<void>.delayed(const Duration(milliseconds: 10));
      expect(looks.take(3), [
        'show watching 1',
        'show watching 2',
        'show watching 3',
      ]);
      expect((await readEntry('e5')).episodesWatched, 0);
      await Future.wait(done);
      expect((await readEntry('e5')).episodesWatched, 3);
      expect(edited, 1);
      // one toast that counts: each press shows the next number
      expect(shown.map((toast) => toast.text), [
        'Episode 1',
        'Episode 2',
        'Episode 3',
      ]);
      expect(looks.last, startsWith('settle e5'));
    });

    test(
      'Undo before the save takes the count back and saves nothing',
      () async {
        await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
        unawaited(early.addEpisode('e5'));
        await Future<void>.delayed(const Duration(milliseconds: 10));
        await shown.last.undo!();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        expect((await readEntry('e5')).episodesWatched, 0);
        expect(edited, 0);
        expect(looks.last, 'drop e5');
      },
    );

    test('a status shows at once, with its count', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
      await early.setStatus('e5', EntryStatus.completed);
      expect(looks.first, 'show completed 12');
      expect((await readEntry('e5')).status, 'completed');
    });

    test('a refused press shows nothing early', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5');
      await early.addEpisode('e5');
      expect(looks, isEmpty);
      expect(shown.single.text, 'Set it to Watching first.');
    });

    test('closing the app saves the presses still waiting', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
      final done = early.addEpisode('e5');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await early.finishEdits();
      await done;
      expect((await readEntry('e5')).episodesWatched, 1);
    });
  });

  test('an undo waits for the edit before it', () async {
    await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
    await actions.addEpisode('e5');
    await Future.wait([shown.single.undo!(), actions.addEpisode('e5')]);
    expect((await readEntry('e5')).episodesWatched, 1);
  });

  test('an episode on a title that is not being watched says why', () async {
    await addTitle(5, '2020-01-01', entryId: 'e5');
    await actions.addEpisode('e5');
    expect(shown.single.text, 'Set it to Watching first.');
    expect(shown.single.undo, isNull);
  });

  test('an episode at the total shows nothing', () async {
    await addTitle(
      5,
      '2020-01-01',
      entryId: 'e5',
      status: 'watching',
      watched: 12,
    );
    await actions.addEpisode('e5');
    expect(shown, isEmpty);
  });

  test('finishing with nothing earlier shows only the mark', () async {
    await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
    await actions.setStatus('e5', EntryStatus.completed);
    expect(shown.single.text, 'Completed');
    expect(shown.single.review, isNull);
  });

  test('finishing a later season offers the review', () async {
    await addPair();
    await actions.setStatus('e2', EntryStatus.completed);
    final toast = shown.single;
    expect(toast.review, isNotNull);
    expect(toast.review!.entryId, 'e2');
    expect(toast.review!.titles.map((title) => title.malId), [1]);
    expect(toast.text, 'Completed. 1 earlier not marked.');
    // the stars rate the title just finished
    expect(toast.rateEntryId, 'e2');
  });

  test('finishing the last episode offers the review too', () async {
    await addPair();
    await actions.addEpisode('e2');
    // the press says Completed at once; the review replaces it once saved
    expect(shown.first.text, 'Completed');
    expect(shown.last.review, isNotNull);
  });

  test('Undo on the review toast takes the finish back', () async {
    await addPair();
    await actions.setStatus('e2', EntryStatus.completed);
    await shown.single.undo!();
    final entry = await readEntry('e2');
    expect(entry.status, 'watching');
    expect(entry.episodesWatched, 11);
  });

  test('no review when the title was already completed', () async {
    await addPair();
    await actions.setStatus('e2', EntryStatus.completed);
    shown.clear();
    await actions.setStatus('e2', EntryStatus.completed);
    expect(shown, isEmpty);
  });

  group('with auto-mark on', () {
    setUp(() async {
      final record = databases.record;
      await record
          .into(record.setting)
          .insert(
            SettingCompanion.insert(
              key: autoMarkEarlierKey,
              value: 'true',
              updatedAt: const Value(1),
            ),
          );
    });

    test('marks the earlier titles and says so, with Undo for all', () async {
      await addPair();
      await actions.setStatus('e2', EntryStatus.completed);
      expect(shown.single.text, 'Also marked 1 earlier');
      expect(shown.single.review, isNull);
      expect((await readEntry('e1')).status, 'completed');
      await shown.single.undo!();
      expect((await readEntry('e1')).status, 'plan_to_watch');
      expect((await readEntry('e2')).status, 'watching');
    });

    test('adds an earlier title that is not on the list', () async {
      await addPair(s1OnList: false);
      await actions.setStatus('e2', EntryStatus.completed);
      final record = databases.record;
      final rows = await record.select(record.entry).get();
      expect(rows.length, 2);
      await shown.single.undo!();
      expect((await record.select(record.entry).get()).length, 1);
    });
  });

  group('the review', () {
    test('marking answers the toast with Undo and keeps its stars', () async {
      await addPair();
      await actions.setStatus('e2', EntryStatus.completed);
      final offer = shown.single.review!;
      shown.clear();
      await actions.acceptReview(offer, offer.titles);
      expect(shown, isEmpty);
      final answer = answered.single;
      expect(answer.text, 'Marked 1 earlier');
      expect(answer.rateEntryId, 'e2');
      expect(answer.review, isNull);
      expect((await readEntry('e1')).status, 'completed');
      await answer.undo!();
      expect((await readEntry('e1')).status, 'plan_to_watch');
    });

    test('Not now saves the reminder and keeps the stars', () async {
      await addPair();
      await actions.setStatus('e2', EntryStatus.completed);
      final offer = shown.single.review!;
      shown.clear();
      await actions.notNow(offer);
      expect(answered.single.text, 'Saved for later.');
      expect(answered.single.rateEntryId, 'e2');
      final record = databases.record;
      final alerts = await record.select(record.alert).get();
      expect(alerts.single.type, 'earlier_unmarked');
      expect(alerts.single.entryId, 'e2');
    });

    test(
      'a review left unanswered is kept for the bell when it is missed',
      () async {
        await addPair();
        await actions.setStatus('e2', EntryStatus.completed);
        shown.single.onMissed!();
        // let the write finish
        await Future<void>.delayed(const Duration(milliseconds: 50));
        final record = databases.record;
        final alerts = await record.select(record.alert).get();
        expect(alerts.single.type, 'earlier_unmarked');
      },
    );

    test(
      'Undo after Not now drops the reminder and brings the review back',
      () async {
        await addPair();
        await actions.setStatus('e2', EntryStatus.completed);
        final offer = shown.single.review!;
        await actions.rate('e2', 7);
        shown.clear();
        await actions.notNow(offer);
        await answered.single.undo!();
        final record = databases.record;
        expect(await record.select(record.alert).get(), isEmpty);
        final back = shown.single;
        expect(back.review, isNotNull);
        expect(back.rating, 7);
        // its Undo still takes the finish back
        await back.undo!();
        expect((await readEntry('e2')).status, 'watching');
      },
    );

    test(
      'Undo after Mark takes the marks back and brings the review back',
      () async {
        await addPair();
        await actions.setStatus('e2', EntryStatus.completed);
        final offer = shown.single.review!;
        shown.clear();
        await actions.acceptReview(offer, offer.titles);
        await answered.single.undo!();
        expect((await readEntry('e1')).status, 'plan_to_watch');
        expect(shown.single.review, isNotNull);
      },
    );

    test('a rating is saved on the finished title', () async {
      await addPair();
      await actions.rate('e2', 8);
      expect((await readEntry('e2')).score, 8);
    });
  });

  test('removing says so, with no Undo', () async {
    await addTitle(5, '2020-01-01', entryId: 'e5');
    await actions.remove(['e5']);
    expect(shown.single.text, 'Removed');
    expect(shown.single.undo, isNull);
    final record = databases.record;
    expect(await record.select(record.entry).get(), isEmpty);
  });

  group('remove with undo', () {
    late List<String> hides;
    late EntryActions undoable;

    setUp(() {
      hides = [];
      undoable = EntryActions(
        databases: databases,
        edits: edits,
        show: shown.add,
        answerReview: answered.add,
        onEdited: () => edited++,
        hide: (ids, {required hidden}) =>
            hides.add('${hidden ? 'hide' : 'show'} ${ids.join(',')}'),
      );
    });

    Future<List<Entry>> entries() =>
        databases.record.select(databases.record.entry).get();

    test('hides at once and keeps the entry while the toast is up', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5');
      await undoable.removeWithUndo(['e5']);
      expect(hides, ['hide e5']);
      expect(shown.single.text, 'Removed');
      expect(shown.single.undo, isNotNull);
      expect(await entries(), hasLength(1));
    });

    test('Undo shows it again and removes nothing', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5');
      await undoable.removeWithUndo(['e5']);
      await shown.single.undo!();
      shown.single.onMissed!();
      await undoable.finishRemovals();
      expect(hides, ['hide e5', 'show e5']);
      expect(await entries(), hasLength(1));
    });

    test('a missed toast removes it for good, once', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5');
      await undoable.removeWithUndo(['e5']);
      shown.single.onMissed!();
      await undoable.finishRemovals();
      await pumpEventQueue();
      expect(await entries(), isEmpty);
      expect(edited, 1);
      await shown.single.undo!();
      expect(hides, ['hide e5']);
    });

    test('an edit to a title waiting on removal keeps it', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5', status: 'watching');
      await undoable.removeWithUndo(['e5']);
      await undoable.addEpisode('e5');
      shown.first.onMissed!();
      await undoable.finishRemovals();
      expect(hides, ['hide e5', 'show e5']);
      expect(await entries(), hasLength(1));
    });

    test('a removal that fails shows the titles again', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5');
      await databases.close();
      await undoable.removeWithUndo(['e5']);
      await undoable.finishRemovals();
      expect(hides, ['hide e5', 'show e5']);
      databases = await openDatabases(folder);
    });

    test('closing the app finishes every removal still waiting', () async {
      await addTitle(5, '2020-01-01', entryId: 'e5');
      await addTitle(6, '2020-01-01', entryId: 'e6');
      await undoable.removeWithUndo(['e5']);
      await undoable.removeWithUndo(['e6']);
      await undoable.finishRemovals();
      expect(await entries(), isEmpty);
    });
  });

  group('from the Detail page', () {
    EarlierTitle title(int malId) =>
        EarlierTitle(malId: malId, name: 'Title $malId', isExtra: false);

    Future<Entry> onlyEntry() =>
        databases.record.select(databases.record.entry).getSingle();

    test(
      'a title is added with the status picked, and Undo removes it',
      () async {
        await addTitle(1, '2020-01-01');

        await actions.add(title(1), EntryStatus.watching);

        expect((await onlyEntry()).status, 'watching');
        expect(shown.single.text, 'Added as Watching');
        await shown.single.undo!();
        expect(
          await databases.record.select(databases.record.entry).get(),
          isEmpty,
        );
      },
    );

    test(
      'a status its airing forbids is refused, and nothing is added',
      () async {
        await addTitle(1, '2030-01-01', airing: 'not_yet_aired');

        await actions.add(
          title(1),
          EntryStatus.watching,
          airing: 'not_yet_aired',
        );

        expect(shown.single.text, 'Not aired yet.');
        expect(
          await databases.record.select(databases.record.entry).get(),
          isEmpty,
        );
      },
    );

    test(
      'a lock the caller did not know of leaves it Planned, said so',
      () async {
        await addTitle(1, '2024-01-01', airing: 'currently_airing');

        await actions.add(title(1), EntryStatus.completed);

        expect((await onlyEntry()).status, 'plan_to_watch');
        expect(shown.single.text, 'Added as Planned');
      },
    );

    test('two quick presses on Add add the title once', () async {
      await addTitle(1, '2020-01-01');

      await Future.wait([
        actions.add(title(1), EntryStatus.watching),
        actions.add(title(1), EntryStatus.watching),
      ]);

      expect((await onlyEntry()).status, 'watching');
    });

    test('added as Completed, it offers the earlier titles', () async {
      await addTitle(1, '2019-01-01', relations: [(2, 'sequel')]);
      await addTitle(2, '2020-01-01', relations: [(1, 'prequel')]);

      await actions.add(title(2), EntryStatus.completed);

      expect(shown.single.review!.titles.single.malId, 1);
    });

    test('the count is set straight to a step, and back down', () async {
      await addTitle(1, '2020-01-01', entryId: 'a', status: 'watching');

      await actions.setEpisodes('a', 7);
      expect((await onlyEntry()).episodesWatched, 7);
      expect(shown.last.text, 'Episode 7');

      await actions.setEpisodes('a', 6);
      expect((await onlyEntry()).episodesWatched, 6);
    });
  });
}

// records what the screens were told, in order
class _Looks implements PendingEdits {
  _Looks(this.log);

  final List<String> log;
  var _serial = 0;

  @override
  int show(String entryId, EntryStatus status, int episodes) {
    log.add('show ${status.name} $episodes');
    return ++_serial;
  }

  @override
  void drop(String entryId) => log.add('drop $entryId');

  @override
  Future<void> settle(String entryId, int serial) async =>
      log.add('settle $entryId');
}
