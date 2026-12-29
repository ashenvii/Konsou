import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/app/entry_actions.dart';
import 'package:konsou/app/find_earlier_titles.dart';
import 'package:konsou/app/toast_host.dart';
import 'package:konsou/app/toast_words.dart';
import 'package:konsou/data/databases.dart';
import 'package:konsou/data/record_database.dart';
import 'package:konsou/library/earlier_titles.dart';
import 'package:konsou/library/entry_edits.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/title_language.dart';

import '../support/detail_rows.dart';
import '../support/test_services.dart' show until;

void main() {
  late Directory folder;
  late Databases databases;
  late EntryEdits edits;
  late EntryActions actions;
  late List<ToastMessage> shown;
  late List<ToastMessage> answered;
  late int edited;
  late int steps;

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('konsou_entry_actions');
    databases = await openDatabases(folder);
    edits = EntryEdits(databases: databases);
    shown = [];
    answered = [];
    edited = 0;
    steps = 0;
    actions = EntryActions(
      databases: databases,
      edits: edits,
      show: shown.add,
      answerReview: answered.add,
      onEdited: () => edited++,
      onStep: () => steps++,
      episodeSettle: const Duration(milliseconds: 20),
    );
  });

  tearDown(() async {
    await databases.close();
    folder.deleteSync(recursive: true);
  });

  /// Puts title [malId] on the list as Plan to watch, entry e[malId].
  Future<void> addPlanned(int malId) => addTitle(
    databases,
    malId,
    '2020-01-01',
    entryId: 'e$malId',
    status: 'plan_to_watch',
  );

  Future<void> addWatching(int malId) => addTitle(
    databases,
    malId,
    '2020-01-01',
    entryId: 'e$malId',
    status: 'watching',
  );

  // titles 1 and 2 in a chain, neither on the list
  Future<void> addSequelPair() async {
    await addTitle(
      databases,
      1,
      '2019-01-01',
      relations: [relate(2, 'sequel')],
    );
    await addTitle(
      databases,
      2,
      '2020-01-01',
      relations: [relate(1, 'prequel')],
    );
  }

  Future<void> turnOnAutoMark() async {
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
  }

  // S1 (1) and S2 (2) in a chain; S2 is on the list at 11 of 12 episodes
  Future<void> addPair({
    String s1Status = 'plan_to_watch',
    bool s1OnList = true,
  }) async {
    await addStory(databases);
    if (s1OnList) {
      await addEntry(databases, 'e1', malId: 1, status: s1Status);
    }
    await addEntry(databases, 'e2', malId: 2, watched: 11);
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
      await addPlanned(5);
      final result = await actions.setStatus('e5', EntryStatus.onHold);
      expect(result, EditResult.done);
      expect(shown.single.text, 'On hold');
      expect(shown.single.undo, isNotNull);
      await shown.single.undo!();
      expect((await readEntry('e5')).status, 'plan_to_watch');
    },
  );

  test('screens are told after an edit and again after its Undo', () async {
    await addPlanned(5);
    await actions.setStatus('e5', EntryStatus.onHold);
    final afterEdit = edited;
    expect(afterEdit, greaterThan(0));
    await shown.single.undo!();
    expect(edited, greaterThan(afterEdit));
  });

  test('a locked status shows the reason and changes nothing', () async {
    await addTitle(
      databases,
      5,
      '2030-01-01',
      airing: 'not_yet_aired',
      entryId: 'e5',
      status: 'plan_to_watch',
    );
    final result = await actions.setStatus('e5', EntryStatus.completed);
    expect(result, EditResult.notAiredYet);
    expect(shown.single.text, 'Not aired yet');
    expect(shown.single.undo, isNull);
    expect((await readEntry('e5')).status, 'plan_to_watch');
  });

  test('an episode shows its number, with Undo', () async {
    await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
    await actions.addEpisode('e5');
    expect(shown.single.text, 'Episode 1');
    await shown.single.undo!();
    expect((await readEntry('e5')).episodesWatched, 0);
  });

  test('two quick presses of minus take two episodes off', () async {
    await addTitle(databases, 5, '2020-01-01', entryId: 'e5', watched: 5);
    await Future.wait([
      actions.stepEpisodes('e5', -1),
      actions.stepEpisodes('e5', -1),
    ]);
    expect((await readEntry('e5')).episodesWatched, 3);
  });

  test('two quick presses add two episodes and finish once', () async {
    await addTitle(databases, 5, '2020-01-01', entryId: 'e5', watched: 10);
    await Future.wait([actions.addEpisode('e5'), actions.addEpisode('e5')]);
    // both counted, and one more has nothing to count
    expect(steps, 2);
    await actions.addEpisode('e5');
    expect(steps, 2);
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

    test('an Add that finds the title already at that status still puts it '
        'on the screens', () async {
      await addWatching(5);

      await early.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.watching,
      );

      expect(looks, ['settle e5 title 5']);
      expect(shown, isEmpty);
    });

    test('Undo on the review an Add offers takes the entry it made off the '
        'screens', () async {
      await addSequelPair();
      await early.add(
        const EarlierTitle(malId: 2, name: 'Title 2', isExtra: false),
        EntryStatus.completed,
      );

      await shown.single.review!.undoFinish!();

      expect(looks.last, startsWith('removed '));
    });

    test('Undo on an Add puts the marked entry back on the screens as it '
        'was', () async {
      await addTitle(
        databases,
        5,
        '2020-01-01',
        entryId: 'e5',
        status: 'plan_to_watch',
      );
      await early.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.watching,
      );
      looks.clear();

      await shown.single.undo!();

      expect(looks, ['settle e5 title 5']);
      expect((await readEntry('e5')).status, 'plan_to_watch');
    });

    test('each press shows at once and the save is one edit', () async {
      await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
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
        await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
        unawaited(early.addEpisode('e5'));
        // the toast comes before the save, how soon depends on the computer
        while (shown.isEmpty) {
          await Future<void>.delayed(const Duration(milliseconds: 1));
        }
        await shown.last.undo!();
        await Future<void>.delayed(const Duration(milliseconds: 120));
        expect((await readEntry('e5')).episodesWatched, 0);
        expect(edited, 0);
        expect(looks.last, 'drop e5');
      },
    );

    test('a status shows at once, with its count', () async {
      await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
      await early.setStatus('e5', EntryStatus.completed);
      expect(looks.first, 'show completed 12');
      expect((await readEntry('e5')).status, 'completed');
    });

    test('a title added is written through with its MAL title', () async {
      await addTitle(databases, 3, '2021-01-01');
      await early.add(
        const EarlierTitle(malId: 3, name: 'Title 3', isExtra: false),
        EntryStatus.watching,
      );
      expect(looks.single, matches(RegExp(r'^settle \S+ title 3$')));
    });

    test('titles marked from the review are written through with their MAL '
        'titles', () async {
      await addPair();
      await early.setStatus('e2', EntryStatus.completed);
      final offer = shown.single.review!;
      looks.clear();
      await early.acceptReview(offer, offer.titles);
      expect(looks, ['settle e1 title 1']);

      // and written through again as they were on its Undo
      looks.clear();
      await answered.single.undo!();
      expect(looks, ['settle e1 title 1']);
      expect((await readEntry('e1')).status, 'plan_to_watch');
    });

    test('titles marked on their own are written through again as they were '
        'on Undo', () async {
      await turnOnAutoMark();
      await addPair();
      await early.setStatus('e2', EntryStatus.completed);
      looks.clear();

      await shown.single.undo!();

      expect(looks, contains('settle e1 title 1'));
      expect((await readEntry('e1')).status, 'plan_to_watch');
    });

    test('a refused press shows nothing early', () async {
      await addPlanned(5);
      await early.addEpisode('e5');
      expect(looks, isEmpty);
      expect(shown.single.text, 'Set it to Watching first');
    });

    test('an uncheck while a finish waits to be saved takes the finish '
        'back', () async {
      await addTitle(databases, 5, '2020-01-01', entryId: 'e5', watched: 11);
      final finish = early.addEpisode('e5');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await early.uncheck('e5');
      await finish;
      expect((await readEntry('e5')).status, isNot('completed'));
    });

    test('closing the app saves the presses still waiting', () async {
      await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
      final done = early.addEpisode('e5');
      await Future<void>.delayed(const Duration(milliseconds: 10));
      await early.finishEdits();
      await done;
      expect((await readEntry('e5')).episodesWatched, 1);
    });
  });

  test('an undo waits for the edit before it', () async {
    await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
    await actions.addEpisode('e5');
    await Future.wait([shown.single.undo!(), actions.addEpisode('e5')]);
    expect((await readEntry('e5')).episodesWatched, 1);
  });

  test('an episode on a title that is not being watched says why', () async {
    await addPlanned(5);
    await actions.addEpisode('e5');
    expect(shown.single.text, 'Set it to Watching first');
    expect(shown.single.undo, isNull);
  });

  test('an episode at the total shows nothing', () async {
    await addTitle(databases, 5, '2020-01-01', entryId: 'e5', watched: 12);
    await actions.addEpisode('e5');
    expect(shown, isEmpty);
  });

  test('finishing with nothing earlier shows only the mark', () async {
    await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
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
    expect(toast.text, 'Completed');
    expect(toast.review!.titles, hasLength(1));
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
    setUp(turnOnAutoMark);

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
      await addPair(s1OnList: false);
      await actions.setStatus('e2', EntryStatus.completed);
      final offer = shown.single.review!;
      shown.clear();
      await actions.notNow(offer);
      expect(answered.single.text, 'Saved for later');
      expect(answered.single.rateEntryId, 'e2');
      final record = databases.record;
      final alerts = await record.select(record.alert).get();
      expect(alerts.single.type, 'earlier_unmarked');
      expect(alerts.single.entryId, 'e2');
    });

    test(
      'a review left unanswered is kept for the bell when it is missed',
      () async {
        await addPair(s1OnList: false);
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
        await addPair(s1OnList: false);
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

    test('Not now keeps no reminder of a title on the list', () async {
      await addPair();
      await actions.setStatus('e2', EntryStatus.completed);
      await actions.notNow(shown.single.review!);
      expect(answered.single.text, reviewLeftText);
      final record = databases.record;
      expect(await record.select(record.alert).get(), isEmpty);
    });

    group('kept for later', () {
      Future<List<int>> reminded() async => [
        for (final title in await readEarlierReminders(
          databases,
          'e2',
          TitleLanguage.romaji,
        ))
          title.malId,
      ];

      // S2 is finished with S1 off the list, and its review put off
      Future<ReviewOffer> putOff() async {
        await addPair(s1OnList: false);
        await actions.setStatus('e2', EntryStatus.completed);
        final offer = shown.single.review!;
        await actions.notNow(offer);
        shown.clear();
        answered.clear();
        return ReviewOffer(
          entryId: 'e2',
          titles: offer.titles,
          isReminder: true,
        );
      }

      test('it stands until the title has any status on the list', () async {
        await putOff();
        expect(await reminded(), [1]);
        await addEntry(databases, 'e1', malId: 1, status: 'dropped');
        expect(await reminded(), isEmpty);
      });

      test('Mark answers it, Undo brings it back, and Redo takes it '
          'again', () async {
        final offer = await putOff();
        await actions.acceptReview(offer, offer.titles);
        expect(await reminded(), isEmpty);
        final record = databases.record;
        expect(await record.select(record.alert).get(), isEmpty);
        await answered.single.undo!();
        expect(await reminded(), [1]);
        await shown.last.redo!();
        expect(await record.select(record.alert).get(), isEmpty);
      });

      test('its close key drops it, with Undo', () async {
        await putOff();
        await actions.dropReminder('e2');
        expect(await reminded(), isEmpty);
        expect(shown.single.text, reminderRemovedText);
        await shown.single.undo!();
        expect(await reminded(), [1]);
        // later than the mark sync has for the first one
        final record = databases.record;
        final mark = (await record.select(record.alertRemoval).get()).single;
        final back = (await record.select(record.alert).get()).single;
        expect(back.createdAt, greaterThan(mark.createdAt));
      });
    });

    test('a rating is saved on the finished title', () async {
      await addPair();
      await actions.rate('e2', 8);
      expect((await readEntry('e2')).score, 8);
    });
  });

  test('removing says so, with no Undo', () async {
    await addPlanned(5);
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
      await addPlanned(5);
      await undoable.removeWithUndo(['e5']);
      expect(hides, ['hide e5']);
      expect(shown.single.text, 'Removed');
      expect(shown.single.undo, isNotNull);
      expect(await entries(), hasLength(1));
    });

    test('Undo shows it again and removes nothing', () async {
      await addPlanned(5);
      await undoable.removeWithUndo(['e5']);
      await shown.single.undo!();
      shown.first.onMissed!();
      await undoable.finishRemovals();
      expect(hides, ['hide e5', 'show e5']);
      expect(await entries(), hasLength(1));
      expect(shown.last.text, 'Back on your list');

      // Redo removes it for good, and its Undo still brings it back
      await shown.last.redo!();
      expect(await entries(), isEmpty);
      await shown.last.undo!();
      expect((await entries()).single.status, 'plan_to_watch');
    });

    test('Ctrl+Z right after a removal leaves no toast saying it is '
        'removed', () async {
      await addPlanned(5);
      final removing = undoable.removeWithUndo(['e5']);
      await undoable.undoLast();
      await removing;
      expect(shown.map((toast) => toast.text), ['Back on your list']);
      expect(hides, ['hide e5', 'show e5']);
    });

    test('an Add of the title while its toast is up keeps it, with the new '
        'status', () async {
      await addPlanned(5);
      await undoable.removeWithUndo(['e5']);

      await undoable.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.watching,
      );
      shown.first.onMissed!();
      await undoable.finishRemovals();

      expect(hides, ['hide e5', 'show e5']);
      expect((await entries()).single.status, 'watching');
    });

    test('an Add at the status it had, while its toast is up, says it is '
        'back', () async {
      await addPlanned(5);
      await undoable.removeWithUndo(['e5']);
      shown.clear();

      await undoable.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.planned,
      );

      expect(hides, ['hide e5', 'show e5']);
      expect(shown.single.text, 'Added as Planned');
    });

    test('an Add that a toast ending is waiting on keeps it, though the toast '
        'ends first', () async {
      await addPlanned(5);
      await undoable.removeWithUndo(['e5']);
      final adding = undoable.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.watching,
      );
      // the toast ends while the add waits for its turn
      shown.first.onMissed!();
      await adding;
      await undoable.finishRemovals();

      expect((await entries()).single.status, 'watching');
    });

    test('Undo on an Add that kept a title waiting on a toast removes it '
        'again', () async {
      await addPlanned(5);
      await undoable.removeWithUndo(['e5']);
      await undoable.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.watching,
      );

      await shown.last.undo!();

      // removed again with Undo, not for good at once
      expect(hides.last, 'hide e5');
      expect(shown.last.text, 'Removed');
      expect(await entries(), hasLength(1));
      shown.last.onMissed!();
      await undoable.finishRemovals();
      expect(await entries(), isEmpty);
    });

    test('Undo on an Add that kept one of several titles starts their whole '
        'removal again', () async {
      await addPlanned(5);
      await addPlanned(6);
      await undoable.removeWithUndo(['e5', 'e6']);
      await undoable.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.watching,
      );

      await shown.last.undo!();

      expect(hides, ['hide e5,e6', 'show e5,e6', 'hide e5,e6']);
    });

    test('a missed toast removes it for good, once', () async {
      await addPlanned(5);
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
      await addTitle(databases, 5, '2020-01-01', entryId: 'e5');
      await undoable.removeWithUndo(['e5']);
      await undoable.addEpisode('e5');
      shown.first.onMissed!();
      await undoable.finishRemovals();
      expect(hides, ['hide e5', 'show e5']);
      expect(await entries(), hasLength(1));
    });

    test('a removal that fails shows the titles again', () async {
      await addPlanned(5);
      await databases.close();
      await undoable.removeWithUndo(['e5']);
      await undoable.finishRemovals();
      expect(hides, ['hide e5', 'show e5']);
      databases = await openDatabases(folder);
    });

    test('closing the app finishes every removal still waiting', () async {
      await addPlanned(5);
      await addPlanned(6);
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
        await addTitle(databases, 1, '2020-01-01');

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
        await addTitle(databases, 1, '2030-01-01', airing: 'not_yet_aired');

        await actions.add(
          title(1),
          EntryStatus.watching,
          airing: 'not_yet_aired',
        );

        expect(shown.single.text, 'Not aired yet');
        expect(
          await databases.record.select(databases.record.entry).get(),
          isEmpty,
        );
      },
    );

    test(
      'a lock the caller did not know of leaves it Planned, said so',
      () async {
        await addTitle(databases, 1, '2024-01-01', airing: 'currently_airing');

        await actions.add(title(1), EntryStatus.completed);

        expect((await onlyEntry()).status, 'plan_to_watch');
        expect(shown.single.text, 'Added as Planned');
      },
    );

    test('two quick presses on Add add the title once', () async {
      await addTitle(databases, 1, '2020-01-01');

      await Future.wait([
        actions.add(title(1), EntryStatus.watching),
        actions.add(title(1), EntryStatus.watching),
      ]);

      expect((await onlyEntry()).status, 'watching');
    });

    test('a second Add that finds the title already on the list with that '
        'status changes nothing and says nothing', () async {
      await addTitle(databases, 1, '2020-01-01');
      await actions.add(title(1), EntryStatus.completed);
      shown.clear();

      await actions.add(title(1), EntryStatus.completed);

      expect(shown, isEmpty);
      expect((await onlyEntry()).status, 'completed');
    });

    test('a second Add that changes the status says so', () async {
      await addTitle(databases, 1, '2020-01-01');
      await actions.add(title(1), EntryStatus.planned);
      shown.clear();

      await actions.add(title(1), EntryStatus.watching);

      expect(shown.single.text, 'Added as Watching');
    });

    test('a second Add that a lock refuses still says so', () async {
      await addTitle(databases, 1, '2024-01-01', airing: 'currently_airing');
      await actions.add(title(1), EntryStatus.planned);
      shown.clear();

      await actions.add(title(1), EntryStatus.completed);

      expect(shown, isNotEmpty);
      expect((await onlyEntry()).status, 'plan_to_watch');
    });

    test('added as Completed, it offers the earlier titles', () async {
      await addSequelPair();

      await actions.add(title(2), EntryStatus.completed);

      expect(shown.single.review!.titles.single.malId, 1);
    });

    test('the count is set straight to a step, and back down', () async {
      await addTitle(databases, 1, '2020-01-01', entryId: 'a');

      await actions.setEpisodes('a', 7);
      expect((await onlyEntry()).episodesWatched, 7);
      expect(shown.last.text, 'Episode 7');

      await actions.setEpisodes('a', 6);
      expect((await onlyEntry()).episodesWatched, 6);
    });
  });

  group('Undo and Redo through the edits', () {
    late List<(List<String>, bool)> lit;

    setUp(() {
      lit = [];
      actions = EntryActions(
        databases: databases,
        edits: edits,
        show: shown.add,
        answerReview: answered.add,
        light: (entryIds, {required returned}) => lit.add((entryIds, returned)),
        episodeSettle: const Duration(milliseconds: 20),
      );
    });

    Future<List<Entry>> readAll() =>
        databases.record.select(databases.record.entry).get();

    test('steps back over every kind of edit, then forward again', () async {
      await addTitle(databases, 5, '2020-01-01', entryId: 'e5', watched: 3);
      await actions.addEpisode('e5');
      await actions.rate('e5', 8);
      await actions.setNotes('e5', 'good');
      await actions.setStatus('e5', EntryStatus.onHold);
      shown.clear();

      for (var i = 0; i < 5; i++) {
        await actions.undoLast();
      }
      expect(shown.map((toast) => toast.text), [
        'Back to Watching',
        'Note put back',
        'Back to no score',
        'Back to episode 3',
      ]);
      expect(shown.every((toast) => toast.redo != null), isTrue);
      var entry = await readEntry('e5');
      expect(
        (entry.status, entry.episodesWatched, entry.score, entry.notes),
        ('watching', 3, null, null),
      );

      shown.clear();
      for (var i = 0; i < 5; i++) {
        await actions.redoLast();
      }
      expect(shown.map((toast) => toast.text), [
        'Episode 4',
        'Score 8',
        'Note changed again',
        'On hold',
      ]);
      entry = await readEntry('e5');
      expect(
        (entry.status, entry.episodesWatched, entry.score, entry.notes),
        ('on_hold', 4, 8, 'good'),
      );
      expect(lit, hasLength(8));
    });

    test('a new edit leaves nothing to redo', () async {
      await addPlanned(5);
      await actions.setStatus('e5', EntryStatus.onHold);
      await actions.undoLast();
      await actions.rate('e5', 6);
      await actions.redoLast();
      expect((await readEntry('e5')).status, 'plan_to_watch');
    });

    test('an edit that changed nothing is no step', () async {
      await addPlanned(5);
      await actions.setStatus('e5', EntryStatus.onHold);
      await actions.setStatus('e5', EntryStatus.onHold);
      await actions.setNotes('e5', '');
      await actions.undoLast();
      expect((await readEntry('e5')).status, 'plan_to_watch');
    });

    test('goes back fifty edits and no further', () async {
      await addPlanned(5);
      for (var i = 0; i < 52; i++) {
        await actions.rate('e5', 1 + i % 2);
      }
      for (var i = 0; i < 60; i++) {
        await actions.undoLast();
      }
      expect(shown, hasLength(50));
      expect((await readEntry('e5')).score, 2);
    });

    test('a title changed by a sync since is left alone, and it says '
        'so', () async {
      await addPlanned(5);
      await actions.setStatus('e5', EntryStatus.onHold);
      // as another device's edit arrives: not through the actions
      await edits.setStatus('e5', EntryStatus.dropped);
      shown.clear();
      await actions.undoLast();
      expect(shown.single.text, changedSinceText);
      expect(shown.single.redo, isNull);
      expect((await readEntry('e5')).status, 'dropped');
      expect(lit, isEmpty);
    });

    test('a removed title comes back, and the edits before its removal can '
        'still be taken back', () async {
      await addPlanned(5);
      await actions.setStatus('e5', EntryStatus.completed);
      await actions.uncheck('e5');
      await actions.removeWithUndo(['e5']);
      await actions.finishRemovals();
      expect(await readAll(), isEmpty);

      await actions.undoLast();
      final back = (await readAll()).single;
      expect(back.status, 'watching');
      expect(lit.single.$1, [back.entryId]);
      expect(lit.single.$2, isTrue);
      // the finished watch comes back to the entry as it is now
      await actions.undoLast();
      expect((await readAll()).single.status, 'completed');
      final record = databases.record;
      expect(
        (await record.select(record.completion).get()).single.entryId,
        back.entryId,
      );
      await actions.undoLast();
      expect((await readAll()).single.status, 'plan_to_watch');
      expect(await record.select(record.completion).get(), isEmpty);
    });

    test('an added title goes and comes back', () async {
      await addTitle(databases, 5, '2020-01-01');
      await actions.add(
        const EarlierTitle(malId: 5, name: 'Title 5', isExtra: false),
        EntryStatus.watching,
      );
      await actions.undoLast();
      expect(await readAll(), isEmpty);
      expect(shown.last.text, 'Removed');
      await actions.redoLast();
      expect((await readAll()).single.status, 'watching');
      expect(shown.last.text, 'Added as Watching');
    });

    test('a finish and the titles it marked are one step', () async {
      await turnOnAutoMark();
      await addPair(s1OnList: false);
      await actions.setStatus('e2', EntryStatus.completed);
      expect(await readAll(), hasLength(2));
      await actions.undoLast();
      expect((await readAll()).single.status, 'watching');
      expect(shown.last.text, '2 titles put back');
      await actions.redoLast();
      expect((await readAll()).map((entry) => entry.status), [
        'completed',
        'completed',
      ]);
    });

    test('presses not saved yet are taken back, and Redo makes them', () async {
      await addTitle(databases, 5, '2020-01-01', entryId: 'e5', watched: 3);
      final pressing = [actions.addEpisode('e5'), actions.addEpisode('e5')];
      await Future<void>.delayed(const Duration(milliseconds: 5));
      await actions.undoLast();
      await Future.wait(pressing);
      expect((await readEntry('e5')).episodesWatched, 3);
      expect(shown.last.text, 'Back to episode 3');
      await actions.redoLast();
      expect((await readEntry('e5')).episodesWatched, 5);
      await actions.undoLast();
      expect((await readEntry('e5')).episodesWatched, 3);
    });

    test('two quick presses of Ctrl+Z take back two edits', () async {
      await addPlanned(5);
      await actions.rate('e5', 4);
      await actions.setStatus('e5', EntryStatus.onHold);
      await Future.wait([actions.undoLast(), actions.undoLast()]);
      final entry = await readEntry('e5');
      expect((entry.status, entry.score), ('plan_to_watch', null));
    });
  });

  test('a refusal is said again for another title, or once another toast '
      'came between', () async {
    await addPlanned(5);
    await addPlanned(6);
    await actions.addEpisode('e5');
    await actions.addEpisode('e5');
    expect(shown, hasLength(1));
    await actions.addEpisode('e6');
    expect(shown, hasLength(2));
    await actions.setStatus('e5', EntryStatus.onHold);
    await actions.addEpisode('e6');
    expect(shown.last.text, 'Set it to Watching first');
    expect(shown, hasLength(4));
  });

  group('a review nobody answered when the app closes', () {
    Future<List<Alert>> kept() =>
        databases.record.select(databases.record.alert).get();

    Future<ToastMessage> finish() async {
      await addPair(s1OnList: false);
      await actions.setStatus('e2', EntryStatus.completed);
      return shown.single;
    }

    test('is kept for later, once', () async {
      final toast = await finish();
      await actions.finishEdits();
      expect((await kept()).single.relatedProviderId, 1);
      // on a phone the toast is still up, and can run out later
      toast.onMissed!();
      await actions.finishEdits();
      expect(await kept(), hasLength(1));
    });

    test('is kept when the finish was still waiting to be saved', () async {
      await addPair(s1OnList: false);
      unawaited(actions.addEpisode('e2'));
      await actions.finishEdits();
      expect((await readEntry('e2')).status, 'completed');
      expect((await kept()).single.relatedProviderId, 1);
    });

    test('goes again when the finish is taken back after all', () async {
      final toast = await finish();
      await actions.finishEdits();
      await toast.undo!();
      expect((await readEntry('e2')).status, isNot('completed'));
      expect(await kept(), isEmpty);
      await actions.finishEdits();
      expect(await kept(), isEmpty);
    });

    test('goes again when it is answered with Mark after all', () async {
      final toast = await finish();
      await actions.finishEdits();
      await actions.acceptReview(toast.review!, toast.review!.titles);
      expect(await kept(), isEmpty);
      await actions.finishEdits();
      expect(await kept(), isEmpty);
    });

    test('Undo on Not now still leaves no reminder behind', () async {
      final toast = await finish();
      await actions.finishEdits();
      await actions.notNow(toast.review!);
      expect(await kept(), hasLength(1));
      await answered.single.undo!();
      expect(await kept(), isEmpty);
    });
  });

  group('a title that cannot be read', () {
    test('says so, and the next press reads it again', () async {
      await expectLater(actions.addEpisode('e5'), throwsStateError);
      await until(() => shown.isNotEmpty);
      expect(shown.single.text, saveFailedText);
      await addWatching(5);
      expect(await actions.addEpisode('e5'), EditResult.done);
      expect((await readEntry('e5')).episodesWatched, 1);
    });

    test('does not keep the rest from being saved at close', () async {
      await addWatching(5);
      final gone = expectLater(actions.addEpisode('gone'), throwsStateError);
      unawaited(actions.addEpisode('e5'));
      await actions.finishEdits();
      await gone;
      expect((await readEntry('e5')).episodesWatched, 1);
    });

    test('a status on it says so too', () async {
      await expectLater(
        actions.setStatus('gone', EntryStatus.onHold),
        throwsStateError,
      );
      await until(() => shown.isNotEmpty);
      expect(shown.single.text, saveFailedText);
    });
  });

  group('an answer or a removal that cannot be saved', () {
    // no entry can change any more
    Future<void> lock() => databases.record.customStatement(
      "CREATE TRIGGER locked BEFORE UPDATE ON entry BEGIN "
      "SELECT RAISE(ABORT, 'disk full'); END",
    );

    test('says so and keeps the review', () async {
      await addPair();
      await actions.setStatus('e2', EntryStatus.completed);
      final offer = shown.single.review!;
      await lock();
      await actions.acceptReview(offer, offer.titles);
      expect(answered.single.text, saveFailedText);
      expect(answered.single.failed, isTrue);
      expect(answered.single.review, same(offer));
    });

    test('an Add says so, with the title', () async {
      await databases.record.customStatement(
        "CREATE TRIGGER full BEFORE INSERT ON entry BEGIN "
        "SELECT RAISE(ABORT, 'disk full'); END",
      );
      await actions.add(
        const EarlierTitle(malId: 5, name: 'Frieren', isExtra: false),
        EntryStatus.planned,
      );
      expect(shown.single.text, saveFailedText);
      expect(shown.single.failed, isTrue);
      expect(shown.single.subject?.name, 'Frieren');
    });

    test('a note or a start date says so', () async {
      await addPlanned(5);
      expect(await actions.setNotes('e5', 'good'), isTrue);
      expect(shown, isEmpty);
      await lock();
      expect(await actions.setNotes('e5', 'better'), isFalse);
      expect(await actions.setStartedDate('e5', DateTime(2024)), isFalse);
      expect(
        [for (final toast in shown) toast.text],
        [saveFailedText, saveFailedText],
      );
      expect((await readEntry('e5')).notes, 'good');
    });

    test('a note on a title that is gone says so', () async {
      expect(await actions.setNotes('gone', 'good'), isFalse);
      expect(shown.single.text, saveFailedText);
    });

    test('says which title stays', () async {
      await addPlanned(5);
      await actions.removeWithUndo(['e5']);
      await databases.record.customStatement(
        "CREATE TRIGGER kept BEFORE INSERT ON deletion BEGIN "
        "SELECT RAISE(ABORT, 'disk full'); END",
      );
      await actions.finishRemovals();
      expect(shown.last.text, saveFailedText);
      expect(shown.last.failed, isTrue);
    });
  });

  test('an answered review knows the newest edit, so a star after it is '
      'undone first', () async {
    await addPair();
    await actions.setStatus('e2', EntryStatus.completed);
    await actions.notNow(shown.single.review!);
    final toast = answered.single;
    expect(toast.newest, same(actions.history.lastDone));
    await actions.rate('e2', 8);
    expect(toast.newest, isNot(same(actions.history.lastDone)));
  });

  group('Undo in the row of a finished title', () {
    test('takes the finish back and leaves the score given since', () async {
      await addPair();
      await actions.addEpisode('e2');
      expect((await readEntry('e2')).status, 'completed');
      await actions.rate('e2', 8);
      await actions.setStatus('e1', EntryStatus.onHold);
      await actions.undoFinish('e2');
      final entry = await readEntry('e2');
      expect((entry.status, entry.episodesWatched), ('watching', 11));
      expect(entry.score, 8);
      expect((await readEntry('e1')).status, 'on_hold');
    });

    test('works on a press that is not saved yet', () async {
      await addPair();
      final pressed = actions.addEpisode('e2');
      await actions.undoFinish('e2');
      await pressed;
      final entry = await readEntry('e2');
      expect((entry.status, entry.episodesWatched), ('watching', 11));
    });

    test('puts one that another device completed on Watching', () async {
      await addTitle(
        databases,
        5,
        '2020-01-01',
        entryId: 'e5',
        status: 'completed',
      );
      await actions.undoFinish('e5');
      expect((await readEntry('e5')).status, 'watching');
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
  int showScore(String entryId, int? score) {
    log.add('show score $score');
    return ++_serial;
  }

  @override
  void drop(String entryId, int serial) => log.add('drop $entryId');

  @override
  void settleRemoved(List<String> entryIds) =>
      log.add('removed ${entryIds.join(',')}');

  @override
  void settle(Entry saved, {int? serial, int? malId}) => log.add(
    ['settle ${saved.entryId}', if (malId != null) 'title $malId'].join(' '),
  );
}
