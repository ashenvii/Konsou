import 'dart:async';

import 'package:flutter/foundation.dart' show VoidCallback;

import '../data/databases.dart';
import '../data/record_database.dart' show Entry;
import '../design/timings.dart';
import '../design/tokens.dart';
import '../detail/title_details.dart';
import '../detail/title_entry.dart';
import '../library/earlier_titles.dart';
import '../library/entry_edits.dart';
import '../library/entry_status.dart';
import '../library/load_library.dart';
import '../net/log.dart';
import 'find_earlier_titles.dart';
import 'toast_host.dart';
import 'toast_words.dart';

/// Where an edit shows before it is saved.
abstract interface class PendingEdits {
  /// Shows [status] and [episodes] for the entry now; returns the serial of
  /// this showing.
  int show(String entryId, EntryStatus status, int episodes);

  /// Shows [score] for the entry now; returns the serial of this showing.
  int showScore(String entryId, int? score);

  /// Takes the showing with [serial] away at once, unless a newer one
  /// replaced it.
  void drop(String entryId, int serial);

  /// Puts what a save left in the record on the screens, and takes the
  /// showing with [serial] away in the same step. [malId] is the title of an
  /// entry just added.
  void settle(Entry saved, {int? serial, int? malId});

  /// Takes entries removed for good off the screens at once.
  void settleRemoved(List<String> entryIds);
}

/// A run of episode presses on one title, shown as they come and saved once
/// after the last.
class _Burst {
  _Burst(this.id, this.facts)
    : status = facts.status,
      episodes = facts.episodes,
      firstStatus = facts.status;

  final String id;
  final EntryFacts facts;
  final EntryStatus firstStatus;

  // what the screens show now
  EntryStatus status;
  int episodes;
  var serial = 0;

  // pressed since the last save began
  var dirty = false;
  var started = false;
  var undone = false;
  Timer? timer;

  // the entry as it was before the first save, for Undo
  UndoEdit? before;
  Future<ToastSubject?>? subject;
  final saved = Completer<EditResult>();
  var result = EditResult.done;

  EntryFacts get shown => (
    status: status,
    episodes: episodes,
    total: facts.total,
    aired: facts.aired,
    airing: facts.airing,
  );
}

/// Entry edits as screens call them, with the toast, undo and review after.
class EntryActions {
  EntryActions({
    required this.databases,
    required this.edits,
    required this.show,
    required this.answerReview,
    this.onEdited,
    this.hide,
    this.pending,
    this.episodeSettle = Timings.episodeSettle,
  });

  /// Shows an edit before it is saved, when the screens can.
  final PendingEdits? pending;

  /// How long episode presses rest before they are saved together.
  final Duration episodeSettle;

  final Databases databases;
  final EntryEdits edits;
  final ToastSink show;

  final ToastSink answerReview;

  final VoidCallback? onEdited;

  /// Hides entries from the Library, or shows them again, while their
  /// removal waits on its toast.
  final void Function(List<String> entryIds, {required bool hidden})? hide;

  // removals waiting on their toast, each with its entries, finished at once
  // if the app closes
  final _waiting = <Future<void> Function(), List<String>>{};

  /// Sets the status. The screens show it at once; it is saved behind any
  /// episode presses already waiting.
  Future<EditResult> setStatus(String entryId, EntryStatus target) async {
    await _flush(entryId);
    final facts = await _inTurn(() => edits.readFacts(entryId));
    final plan = planStatus(facts, target);
    final changes =
        plan.result == EditResult.done &&
        (plan.status != facts.status || plan.episodes != facts.episodes);
    final serial = changes
        ? pending?.show(entryId, plan.status, plan.episodes)
        : null;
    return _run(
      entryId,
      () => edits.setStatus(entryId, target),
      serial: serial,
    );
  }

  /// One episode more. A run of presses shows each at once and is saved as
  /// one edit, with one toast that counts, once the presses rest.
  Future<EditResult> addEpisode(String entryId) => stepEpisodes(entryId, 1);

  Future<EditResult> removeEpisode(String entryId) => stepEpisodes(entryId, -1);

  /// [by] episodes more, or fewer when negative: a held key steps by more.
  Future<EditResult> stepEpisodes(String entryId, int by) =>
      _press(entryId, (shown) => shown + by);

  Future<EditResult> setEpisodes(String entryId, int count) =>
      _press(entryId, (_) => count);

  // the burst each title has while presses on it wait to be saved
  final _bursts = <String, Future<_Burst>>{};
  final _live = <String, _Burst>{};

  Future<_Burst> _burstFor(String entryId) =>
      _bursts[entryId] ??= _inTurn(() => edits.readFacts(entryId))
          .then((facts) {
            final burst = _Burst(entryId, facts);
            _live[entryId] = burst;
            return burst;
          });

  Future<EditResult> _press(
    String entryId,
    int Function(int shown) target,
  ) async {
    _keep(entryId);
    final burst = await _burstFor(entryId);
    // a burst that ended while this press waited for it is not reused
    if (_live[entryId] != burst) return _press(entryId, target);
    final plan = planEpisodes(burst.shown, target(burst.episodes));
    if (plan.episodes == burst.episodes && plan.status == burst.status) {
      if (plan.result != EditResult.done) _explainRefusal(plan.result);
      if (!burst.dirty && !burst.started) _end(burst);
      return plan.result;
    }
    burst
      ..status = plan.status
      ..episodes = plan.episodes
      ..result = plan.result
      ..dirty = true;
    burst.serial = pending?.show(entryId, burst.status, burst.episodes) ?? 0;
    burst.timer?.cancel();
    burst.timer = Timer(episodeSettle, () => unawaited(_save(burst)));
    // the toast follows the count by a read of the title; the count is already
    // on screen
    burst.subject ??= _subject(entryId).catchError((Object _) => null);
    // said as the press was made, though the title is read a moment later
    final text = burst.status == burst.firstStatus
        ? formatEpisodeAdded(burst.episodes)
        : burst.status.label;
    final subject = await burst.subject;
    if (!burst.undone) {
      show(ToastMessage(text, undo: _undoBurst(burst), subject: subject));
    }
    return burst.saved.future;
  }

  // saves what the burst shows as one edit, in its turn
  Future<void> _save(_Burst burst) => _inTurn(() async {
    if (burst.undone || !burst.dirty) return;
    burst
      ..dirty = false
      ..started = true;
    final entryId = burst.id;
    final serial = burst.serial;
    final firstSave = burst.before == null;
    final UndoEdit before;
    final ({EntryStatus status, int episodes}) was;
    final EditResult result;
    try {
      before = burst.before ??= await edits.snapshot([entryId]);
      was = await _progress(entryId);
      result = await edits.setEpisodes(entryId, burst.episodes);
    } catch (error, stack) {
      logError('entries', 'episode save failed', error, stack);
      // presses made while it ran are taken back with it, not saved after;
      // an earlier save of the run stands, and its Undo stays on offer
      burst
        ..timer?.cancel()
        ..dirty = false
        ..undone = firstSave;
      pending?.drop(entryId, burst.serial);
      _end(burst);
      unawaited(
        _explainFailure(entryId, undo: firstSave ? null : _undoBurst(burst)),
      );
      return;
    }
    onEdited?.call();
    final Entry saved;
    try {
      saved = (await _entry(entryId))!;
    } catch (error, stack) {
      // saved, but not read back: the record's next read shows what was
      // saved, and presses still waiting are saved as usual
      logError('entries', 'saved count not read back', error, stack);
      if (!burst.dirty) {
        pending?.drop(entryId, burst.serial);
        _end(burst);
      }
      return;
    }
    final now = _progressOf(saved);
    pending?.settle(saved, serial: serial);
    final changed = was.status != now.status || was.episodes != now.episodes;
    final finished =
        now.status == EntryStatus.completed &&
        was.status != EntryStatus.completed;
    if (!burst.dirty) _end(burst, saved: false);
    try {
      if (!changed) {
        _explainRefusal(result);
      } else if (finished && await _offerEarlier(entryId, before)) {
        return;
      } else if (result != EditResult.done) {
        _explainRefusal(result);
      }
    } finally {
      // the presses are answered once the whole save, review included, is done
      if (!burst.dirty && !burst.saved.isCompleted) {
        burst.saved.complete(burst.result);
      }
    }
  });

  void _end(_Burst burst, {bool saved = true}) {
    if (_live[burst.id] == burst) {
      _live.remove(burst.id);
      _bursts.remove(burst.id);
    }
    if (saved && !burst.saved.isCompleted) burst.saved.complete(burst.result);
  }

  Undo _undoBurst(_Burst burst) => () async {
    if (burst.undone) return;
    burst.timer?.cancel();
    final entryId = burst.id;
    if (!burst.started) {
      // nothing was saved: the screens go back to what they had
      burst.undone = true;
      pending?.drop(entryId, burst.serial);
      _end(burst);
      return;
    }
    burst.undone = true;
    await _inTurn(() async {
      await burst.before!.run();
      onEdited?.call();
      await _showSaved(entryId);
    });
    _end(burst);
  };

  // what is saved for the entry, put on the screens at once
  Future<void> _showSaved(String entryId) async {
    final sink = pending;
    if (sink == null) return;
    final saved = (await _entry(entryId))!;
    final now = _progressOf(saved);
    sink.settle(saved, serial: sink.show(entryId, now.status, now.episodes));
  }

  // the title's waiting presses are saved now
  Future<void> _flush(String entryId) async {
    final burst = _live[entryId] ?? await _bursts[entryId];
    if (burst == null) return;
    burst.timer?.cancel();
    if (burst.dirty) {
      await _save(burst);
    } else {
      await _inTurn(() async {});
    }
  }

  /// Saves every press still waiting, as the app closes.
  Future<void> finishEdits() async {
    for (final entryId in [..._bursts.keys]) {
      await _flush(entryId);
    }
  }

  Future<EditResult> uncheck(String entryId) async {
    // a finish still waiting is saved first, so there is one to take back
    await _flush(entryId);
    return _run(entryId, () => edits.uncheck(entryId));
  }

  Future<EditResult> rewatch(String entryId) =>
      _run(entryId, () => edits.rewatch(entryId));

  /// Adds a title that is not on the list with the status the user picked.
  /// Completed starts the earlier-titles check, as any finish does.
  Future<void> add(
    EarlierTitle title,
    EntryStatus status, {
    String? airing,
  }) => _inTurn(() async {
    if (_refusedOnAdd(status, airing)) return;
    final mark = await edits.markEarlier(
      [title],
      status: status,
      withName: true,
    );
    // an entry still waiting on its removal's toast is added back, not lost
    // when the toast ends, and the toast says so
    final kept = [
      for (final saved in mark.saved.values) ..._keep(saved.entryId),
    ];
    _settleMarked(mark);
    // a second press on a title the first one added already finds it so; a
    // lock that refused it still says so below
    if (kept.isEmpty &&
        mark.applied == 0 &&
        mark.added.isEmpty &&
        mark.saved[title.malId]?.status == status.value) {
      return;
    }
    onEdited?.call();
    // its Undo takes back the add and starts the removal it stopped again,
    // with Undo of its own
    final undo = UndoEdit(() async {
      await _undoMark(mark);
      if (kept.isNotEmpty) await removeWithUndo(kept);
    });
    final added = await readEntryOnPage(databases, title.malId);
    if (added == null) return;
    if (added.status == EntryStatus.completed &&
        await _offerEarlier(added.entryId, undo)) {
      return;
    }
    // a lock the caller could not see leaves it Planned, and the toast says so
    show(
      ToastMessage(
        formatAddedAs(added.status),
        undo: _undoable(undo.run),
        subject: await _subject(added.entryId),
      ),
    );
  });

  /// Sets [status] on the title's entry, or adds the title with it when it is
  /// not on the list.
  Future<void> setOrAdd(
    EarlierTitle title,
    EntryStatus status, {
    String? airing,
  }) async {
    final entryId = title.entryId;
    entryId != null
        ? await setStatus(entryId, status)
        : await add(title, status, airing: airing);
  }

  // notes and dates change nothing the Library shows, so it is not told
  Future<void> setNotes(String entryId, String text) =>
      _inTurn(() => edits.setNotes(entryId, text));

  Future<void> setStartedDate(String entryId, DateTime? date) =>
      _inTurn(() => edits.setStartedDate(entryId, date));

  // the locks the status menu has, for a title with no entry to ask yet
  bool _refusedOnAdd(EntryStatus status, String? airing) {
    final locked = findAiringLock(airing, status);
    if (locked != null) _explainRefusal(locked);
    return locked != null;
  }

  Future<void> remove(List<String> entryIds) => _inTurn(() async {
    // read before the entry is gone
    final subject = await _subjectOf(entryIds);
    await edits.remove(entryIds);
    pending?.settleRemoved(entryIds);
    onEdited?.call();
    show(ToastMessage(formatRemoved(entryIds.length), subject: subject));
  });

  /// Takes [entryIds] out of the Library at once, with Undo on the toast.
  /// They are removed for good only when the toast goes without Undo, or the
  /// app closes ([finishRemovals]), so sync never hears of a removal that is
  /// taken back. Done once the toast is up.
  Future<void> removeWithUndo(List<String> entryIds) async {
    // a removal leaves the waiting set once, by Undo, an edit or finishing;
    // finishing takes it in its own turn, so an edit queued before still
    // keeps its entry
    Future<void> finish() => _inTurn(() async {
      final left = _waiting.remove(finish);
      if (left == null) return;
      await _removeNow(left);
    });

    hide?.call(entryIds, hidden: true);
    _waiting[finish] = entryIds;
    // hidden at once; the toast follows once its title is read, and says
    // only what happened if it cannot be read
    final subject = await _subjectOf(entryIds).catchError((Object _) => null);
    show(
      ToastMessage(
        formatRemoved(entryIds.length),
        undo: () async {
          if (_waiting.remove(finish) == null) return;
          hide?.call(entryIds, hidden: false);
        },
        onMissed: finish,
        subject: subject,
      ),
    );
  }

  /// The title a toast about [entryId] shows: the name its page goes by,
  /// else the entry's own, and the MAL id for its cover. Null when the entry
  /// is gone or has no name.
  Future<ToastSubject?> _subject(String entryId) async {
    final entry = await readEntry(databases, entryId);
    if (entry == null) return null;
    final malId = entry.malId;
    final page = malId == null
        ? null
        : await readTitleDetails(
            databases,
            malId,
            await readTitleLanguage(databases.record),
          );
    final name = page?.name ?? entry.name;
    if (name == null || name.isEmpty) return null;
    return (name: name, malId: malId);
  }

  // one title's subject; several titles have none
  Future<ToastSubject?> _subjectOf(List<String> entryIds) async =>
      entryIds.length == 1 ? _subject(entryIds.single) : null;

  /// Finishes every removal still waiting on its toast.
  Future<void> finishRemovals() async {
    for (final finish in [..._waiting.keys]) {
      await finish();
    }
  }

  // removes [entryIds] for good, now
  Future<void> _removeNow(List<String> entryIds) async {
    try {
      await edits.remove(entryIds);
      pending?.settleRemoved(entryIds);
    } catch (error, stack) {
      // not removed after all: the titles come back
      logError('entries', 'remove failed', error, stack);
      hide?.call(entryIds, hidden: false);
    }
    onEdited?.call();
  }

  // an edit to an entry whose removal waits on its toast, from Quick search
  // or its page, keeps the entry: the removal is dropped and its titles show
  // again, as the Library shows a row of several titles whole. Returns the
  // titles it brought back
  List<String> _keep(String entryId) {
    final kept = <String>[];
    for (final MapEntry(key: finish, value: entryIds)
        in _waiting.entries.toList()) {
      if (!entryIds.contains(entryId)) continue;
      _waiting.remove(finish);
      hide?.call(entryIds, hidden: false);
      kept.addAll(entryIds);
    }
    return kept;
  }

  Future<void> acceptReview(
    ReviewOffer offer,
    List<EarlierTitle> chosen, {
    EntryStatus status = EntryStatus.completed,
  }) => _inTurn(() async {
    if (chosen.isEmpty) return;
    final mark = await edits.markEarlier(chosen, status: status);
    _settleMarked(mark);
    onEdited?.call();
    answerReview(
      ToastMessage(
        formatReviewMarked(mark.applied, status),
        undo: _backToReview(offer, () => _undoMark(mark)),
        rateEntryId: offer.entryId,
        subject: await _subject(offer.entryId),
      ),
    );
  });

  Future<void> notNow(ReviewOffer offer) => _inTurn(() async {
    final saved = await edits.saveEarlierUnmarked(offer.entryId, offer.titles);
    answerReview(
      ToastMessage(
        reviewSavedForLater,
        undo: _backToReview(offer, saved.run),
        rateEntryId: offer.entryId,
        subject: await _subject(offer.entryId),
      ),
    );
  });

  Undo _backToReview(ReviewOffer offer, Undo takeBack) =>
      () => _inTurn(() async {
        await takeBack();
        onEdited?.call();
        show(
          _reviewToast(
            offer,
            rating: await _score(offer.entryId),
            subject: await _subject(offer.entryId),
          ),
        );
      });

  ToastMessage _reviewToast(
    ReviewOffer offer, {
    int? rating,
    ToastSubject? subject,
  }) {
    final undoFinish = offer.undoFinish;
    return ToastMessage(
      formatReviewOffered(offer.titles.length),
      subject: subject,
      undo: undoFinish == null ? null : _undoable(undoFinish),
      review: offer,
      rateEntryId: offer.entryId,
      rating: rating,
      onMissed: () =>
          _inTurn(() => edits.saveEarlierUnmarked(offer.entryId, offer.titles)),
    );
  }

  Future<int?> _score(String entryId) async => (await _entry(entryId))?.score;

  Future<Entry?> _entry(String entryId) => (databases.record.select(
    databases.record.entry,
  )..where((row) => row.entryId.equals(entryId))).getSingleOrNull();

  /// Sets the entry's score. A failed save is taken back and said on a toast,
  /// unless [quietFailure]: the caller says it then.
  Future<void> rate(String entryId, int? score, {bool quietFailure = false}) {
    _keep(entryId);
    final serial = pending?.showScore(entryId, score);
    return _inTurn(() async {
      try {
        await edits.setScore(entryId, score);
      } catch (_) {
        if (serial != null) pending!.drop(entryId, serial);
        if (!quietFailure) unawaited(_explainFailure(entryId));
        rethrow;
      }
      onEdited?.call();
      Entry? saved;
      try {
        saved = await _entry(entryId);
      } catch (error, stack) {
        logError('entries', 'saved score not read back', error, stack);
      }
      // an entry removed meanwhile, or not read back, keeps no press
      if (saved == null) {
        if (serial != null) pending!.drop(entryId, serial);
        return;
      }
      pending?.settle(saved, serial: serial);
    });
  }

  // one edit at a time, so two quick presses never read the same old count
  var _turn = Future<void>.value();

  Future<T> _inTurn<T>(Future<T> Function() action) {
    final result = _turn.then((_) => action());
    _turn = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<EditResult> _run(
    String entryId,
    Future<EditResult> Function() edit, {
    int? serial,
  }) {
    _keep(entryId);
    return _inTurn(() async {
      try {
        return await _runNow(entryId, edit, serial);
      } catch (_) {
        // however it failed, the press does not stay over the saved values
        if (serial != null) pending!.drop(entryId, serial);
        rethrow;
      }
    });
  }

  Future<EditResult> _runNow(
    String entryId,
    Future<EditResult> Function() edit,
    int? serial,
  ) async {
    final UndoEdit before;
    final ({EntryStatus status, int episodes}) was;
    final EditResult result;
    try {
      before = await edits.snapshot([entryId]);
      was = await _progress(entryId);
      result = await edit();
    } catch (_) {
      unawaited(_explainFailure(entryId));
      rethrow;
    }
    onEdited?.call();
    final Entry saved;
    try {
      saved = (await _entry(entryId))!;
    } catch (error, stack) {
      // saved, but not read back: the record's next read shows it
      logError('entries', 'saved entry not read back', error, stack);
      if (serial != null) pending!.drop(entryId, serial);
      return result;
    }
    final now = _progressOf(saved);
    pending?.settle(saved, serial: serial);
    final changed = was.status != now.status || was.episodes != now.episodes;
    if (!changed) {
      _explainRefusal(result);
      return result;
    }
    final finished =
        now.status == EntryStatus.completed &&
        was.status != EntryStatus.completed;
    if (finished && await _offerEarlier(entryId, before)) return result;
    if (result != EditResult.done) {
      // the episode went in but the show could not be finished
      _explainRefusal(result);
      return result;
    }
    show(
      ToastMessage(
        _describe(was, now),
        undo: _undoable(before.run, entryId: entryId),
        subject: await _subject(entryId),
      ),
    );
    return result;
  }

  EditResult? _lastRefusal;
  final _clock = Stopwatch()..start();
  var _lastRefusalAt = Duration.zero;

  void _explainRefusal(EditResult result) {
    final reason = formatRefusal(result);
    if (reason == null) return;
    final now = _clock.elapsed;
    // a held key presses again and again: a reason is said once while its
    // toast is up
    if (result == _lastRefusal &&
        now - _lastRefusalAt < Tokens.toastMessageTime) {
      return;
    }
    _lastRefusal = result;
    _lastRefusalAt = now;
    show(ToastMessage(reason));
  }

  // titles marked or added show at once, before anything else is read
  void _settleMarked(EarlierMark mark) {
    for (final MapEntry(key: malId, value: saved) in mark.saved.entries) {
      pending?.settle(saved, malId: malId);
    }
  }

  // takes [mark] back and puts each entry on the screens as it is again: the
  // ones it made leave, and are not read, the ones it changed show what they
  // were
  Future<void> _undoMark(EarlierMark mark) async {
    await mark.undo.run();
    final sink = pending;
    if (sink == null) return;
    if (mark.added.isNotEmpty) sink.settleRemoved(mark.added);
    for (final MapEntry(key: malId, value: marked) in mark.saved.entries) {
      final saved = await _entry(marked.entryId);
      if (saved != null) sink.settle(saved, malId: malId);
    }
  }

  Future<bool> _offerEarlier(String entryId, UndoEdit finish) async {
    final language = await readTitleLanguage(databases.record);
    final titles = await findEarlierTitles(databases, entryId, language);
    if (titles.isEmpty) return false;
    if (await edits.readAutoMarkEarlier()) {
      final marked = await edits.markEarlier(titles);
      _settleMarked(marked);
      onEdited?.call();
      final subject = await _subject(entryId);
      show(
        ToastMessage(
          formatAutoMarked(titles.length),
          subject: subject,
          undo: _undoable(() async {
            await _undoMark(marked);
            await finish.run();
          }),
        ),
      );
      return true;
    }
    show(
      _reviewToast(
        ReviewOffer(entryId: entryId, titles: titles, undoFinish: finish.run),
        subject: await _subject(entryId),
      ),
    );
    return true;
  }

  Future<({EntryStatus status, int episodes})> _progress(
    String entryId,
  ) async => _progressOf((await _entry(entryId))!);

  ({EntryStatus status, int episodes}) _progressOf(Entry entry) => (
    status: EntryStatus.parse(entry.status),
    episodes: entry.episodesWatched,
  );

  // a save that failed: its press is already taken back. [undo] takes back
  // what an earlier save of the same run did
  Future<void> _explainFailure(String entryId, {Undo? undo}) async => show(
    ToastMessage(
      saveFailedText,
      undo: undo,
      subject: await _subject(entryId).catchError((Object _) => null),
    ),
  );

  String _describe(
    ({EntryStatus status, int episodes}) was,
    ({EntryStatus status, int episodes}) now,
  ) => was.status == now.status
      ? formatEpisodeAdded(now.episodes)
      : now.status.label;

  Undo _undoable(Undo run, {String? entryId}) =>
      () => _inTurn(() async {
        await run();
        onEdited?.call();
        if (entryId != null) await _showSaved(entryId);
      });
}
