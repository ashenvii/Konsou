import 'dart:async';

import 'package:flutter/foundation.dart' show VoidCallback;

import '../data/databases.dart';
import '../data/record_database.dart' show Entry;
import '../design/timings.dart';
import '../design/tokens.dart';
import '../detail/title_details.dart';
import '../detail/title_entry.dart';
import '../library/earlier_titles.dart';
import '../library/entry_copies.dart';
import '../library/entry_edits.dart';
import '../library/entry_status.dart';
import '../library/load_library.dart';
import '../net/log.dart';
import 'edit_history.dart';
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

  // the run in the history, from its first press
  HistoryStep? step;

  // taken back while a save of it runs: nothing more is said
  var quiet = false;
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
    required this._show,
    required this.answerReview,
    this.onEdited,
    this.onStep,
    this.hide,
    this.pending,
    this.keepRows,
    this.light,
    EditHistory? history,
    this.episodeSettle = Timings.episodeSettle,
  }) : history = history ?? EditHistory();

  /// The edits Undo and Redo step through.
  final EditHistory history;

  /// Keeps the entries' Library rows where they are, before Undo or Redo
  /// changes them.
  final void Function(List<String> entryIds)? keepRows;

  /// Lights the entries' Library rows, once Undo or Redo has changed them;
  /// [returned] when they were off the list.
  final void Function(List<String> entryIds, {required bool returned})? light;

  /// Shows an edit before it is saved, when the screens can.
  final PendingEdits? pending;

  /// How long episode presses rest before they are saved together.
  final Duration episodeSettle;

  final Databases databases;
  final EntryEdits edits;
  final ToastSink _show;

  final ToastSink answerReview;

  final VoidCallback? onEdited;

  /// Answers a press that changed the episode count, as it shows.
  final VoidCallback? onStep;

  /// Hides entries from the Library, or shows them again, while their
  /// removal waits on its toast.
  final void Function(List<String> entryIds, {required bool hidden})? hide;

  // removals waiting on their toast, each with its entries, finished at once
  // if the app closes
  final _waiting = <Future<void> Function(), HistoryStep>{};

  // reviews offered and not answered yet, each with what was already kept of
  // it for later
  final _offers = <ReviewOffer, UndoEdit?>{};

  /// Sets the status. The screens show it at once; it is saved behind any
  /// episode presses already waiting.
  Future<EditResult> setStatus(String entryId, EntryStatus target) async {
    await _flush(entryId);
    final facts = await _readFacts(entryId);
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
      _bursts[entryId] ??= _startBurst(entryId);

  Future<_Burst> _startBurst(String entryId) async {
    try {
      final facts = await _readFacts(entryId);
      return _live[entryId] = _Burst(entryId, facts);
    } catch (_) {
      // kept, it would fail every later press and the save at close
      _bursts.remove(entryId);
      rethrow;
    }
  }

  Future<EntryFacts> _readFacts(String entryId) async {
    try {
      return await _inTurn(() => edits.readFacts(entryId));
    } catch (_) {
      unawaited(_explainFailure(entryId));
      rethrow;
    }
  }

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
      if (!burst.dirty && !burst.started) _end(burst);
      if (plan.result != EditResult.done) {
        await _explainRefusal(entryId, plan.result);
      }
      return plan.result;
    }
    burst
      ..status = plan.status
      ..episodes = plan.episodes
      ..result = plan.result
      ..dirty = true;
    burst.serial = pending?.show(entryId, burst.status, burst.episodes) ?? 0;
    onStep?.call();
    if (burst.step == null) history.add(burst.step = _buildBurstStep(burst));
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
    if (!burst.undone && !burst.quiet) {
      show(
        ToastMessage(
          text,
          undo: _undoOf(burst.step!),
          step: burst.step!,
          subject: subject,
          finishes: burst.status == EntryStatus.completed ? entryId : null,
          kind: burst.status == burst.firstStatus
              ? ToastKind.confirms
              : ToastKind.news,
        ),
      );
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
    final step = burst.step!;
    final firstSave = step.before == null;
    final ({EntryStatus status, int episodes}) was;
    final EditResult result;
    try {
      final before = step.before ?? await edits.copyEntries([entryId]);
      was = await _progress(entryId);
      result = await edits.setEpisodes(entryId, burst.episodes);
      step.before = before;
    } catch (error, stack) {
      logError('entries', 'episode save failed', error, stack);
      // presses made while it ran are taken back with it, not saved after;
      // an earlier save of the run stands, and its Undo stays on offer
      burst
        ..timer?.cancel()
        ..dirty = false
        ..undone = firstSave;
      if (firstSave) history.drop(step);
      pending?.drop(entryId, burst.serial);
      _end(burst);
      unawaited(_explainFailure(entryId, step: firstSave ? null : step));
      return;
    }
    onEdited?.call();
    final Entry saved;
    try {
      step.after = await edits.copyEntries([entryId]);
      saved = step.after![entryId]!.entry;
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
      if (burst.quiet) return;
      if (!changed) {
        await _explainRefusal(entryId, result);
      } else if (finished && await _offerEarlier(entryId, step)) {
        return;
      } else if (result != EditResult.done) {
        await _explainRefusal(entryId, result);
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
    final step = burst.step;
    if (!burst.dirty) step?.finish = null;
    // a run that ended where it began is no edit
    if (step != null &&
        !burst.undone &&
        !burst.dirty &&
        !_isChange(step.before, step.after)) {
      history.drop(step);
    }
    if (saved && !burst.saved.isCompleted) burst.saved.complete(burst.result);
  }

  bool _isChange(EntryCopies? before, EntryCopies? after) =>
      before != null &&
      after != null &&
      findChangedEntries(before, after).isNotEmpty;

  HistoryStep _buildBurstStep(_Burst burst) {
    final step = HistoryStep();
    return step
      ..cancel = () {
        if (burst.started) return false;
        // nothing was saved: the screens go back to what they had
        burst.timer?.cancel();
        burst.undone = true;
        pending?.drop(burst.id, burst.serial);
        _end(burst);
        step
          ..repeat = (() => edits.setEpisodes(burst.id, burst.episodes))
          ..before = {burst.id: null}
          ..backText = burst.status == burst.firstStatus
              ? formatBackToEpisode(burst.facts.episodes)
              : formatBackToStatus(burst.firstStatus);
        return true;
      }
      ..finish = () async {
        burst
          ..quiet = true
          ..timer?.cancel();
        // a press from here on is an edit of its own
        if (_live[burst.id] == burst) {
          _live.remove(burst.id);
          _bursts.remove(burst.id);
        }
        if (burst.dirty) await _save(burst);
      };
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

  /// Saves every press still waiting and keeps every review not answered for
  /// later, as the app closes. One that fails does not stop the rest.
  Future<void> finishEdits() async {
    for (final entryId in [..._bursts.keys]) {
      try {
        await _flush(entryId);
      } catch (error, stack) {
        logError('entries', 'waiting presses not saved', error, stack);
      }
    }
    for (final offer in [..._offers.keys]) {
      await _keepOffer(offer);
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
    final EarlierMark mark;
    try {
      mark = await edits.markEarlier([title], status: status, withName: true);
    } catch (error, stack) {
      logError('entries', 'add failed', error, stack);
      show(
        ToastMessage(
          saveFailedText,
          failed: true,
          subject: (name: title.name, malId: title.malId),
        ),
      );
      return;
    }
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
    final step = await _record(mark.before, whole: true);
    final takeBack = kept.isEmpty ? null : () => removeWithUndo(kept);
    step?.onUndone = takeBack;
    final added = await readEntryOnPage(databases, title.malId);
    if (added == null) return;
    if (added.status == EntryStatus.completed &&
        await _offerEarlier(added.entryId, step)) {
      return;
    }
    // a lock the caller could not see leaves it Planned, and the toast says so
    show(
      ToastMessage(
        formatAddedAs(added.status),
        undo: step == null ? takeBack : _undoOf(step),
        step: step,
        subject: await _subject(added.entryId),
        kind: kept.isEmpty && added.status == status
            ? ToastKind.confirms
            : ToastKind.news,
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

  /// False when it could not be saved, which the toast says.
  Future<bool> setNotes(String entryId, String text) =>
      _saveField(entryId, () => edits.setNotes(entryId, text));

  /// False when it could not be saved, which the toast says.
  Future<bool> setStartedDate(String entryId, DateTime? date) =>
      _saveField(entryId, () => edits.setStartedDate(entryId, date));

  // notes and dates change nothing the Library shows, so it is not told
  Future<bool> _saveField(String entryId, Future<void> Function() edit) =>
      _inTurn(() async {
        try {
          // an edit to an entry that is gone does nothing and says nothing
          if (await _entry(entryId) == null) throw StateError('entry is gone');
          await _recorded(entryId, edit);
          return true;
        } catch (error, stack) {
          logError('entries', 'note or date save failed', error, stack);
          await _explainFailure(entryId);
          return false;
        }
      });

  // [edit] on one entry, kept in the history
  Future<HistoryStep?> _recorded(
    String entryId,
    Future<void> Function() edit,
  ) async {
    final before = await edits.copyEntries([entryId]);
    await edit();
    return _record(before);
  }

  // keeps an edit just saved in the history, or nothing when it changed
  // nothing. An edit that cannot be read back is saved all the same, but has
  // no Undo
  Future<HistoryStep?> _record(EntryCopies before, {bool whole = false}) async {
    try {
      final after = await edits.copyEntries([...before.keys], whole: whole);
      if (!_isChange(before, after)) return null;
      final step = HistoryStep(before: before, after: after);
      history.add(step);
      return step;
    } catch (error, stack) {
      logError('entries', 'edit not kept for undo', error, stack);
      return null;
    }
  }

  // the locks the status menu has, for a title with no entry to ask yet
  bool _refusedOnAdd(EntryStatus status, String? airing) {
    final locked = findAiringLock(airing, status);
    if (locked != null) unawaited(_explainRefusal(null, locked));
    return locked != null;
  }

  Future<void> remove(List<String> entryIds) => _inTurn(() async {
    // read before the entry is gone
    final subject = await _subjectOf(entryIds);
    final before = await edits.copyEntries(entryIds, whole: true);
    await edits.remove(entryIds);
    await _record(before);
    pending?.settleRemoved(entryIds);
    onEdited?.call();
    show(ToastMessage(formatRemoved(entryIds.length), subject: subject));
  });

  /// Takes [entryIds] out of the Library at once, with Undo on the toast.
  /// They are removed for good only when the toast goes without Undo, or the
  /// app closes ([finishRemovals]), so sync never hears of a removal that is
  /// taken back. Done once the toast is up.
  Future<void> removeWithUndo(List<String> entryIds) async {
    final step = HistoryStep(after: {for (final id in entryIds) id: null});
    // a removal leaves the waiting set once, by Undo, an edit or finishing;
    // finishing takes it in its own turn, so an edit queued before still
    // keeps its entry
    Future<void> finish() => _inTurn(() async {
      if (_waiting.remove(finish) == null) return;
      await _removeNow(entryIds, step);
    });

    step.cancel = () {
      if (_waiting.remove(finish) == null) return false;
      hide?.call(entryIds, hidden: false);
      return true;
    };
    hide?.call(entryIds, hidden: true);
    _waiting[finish] = step;
    history.add(step);
    // hidden at once; the toast follows once its title is read, and says
    // only what happened if it cannot be read
    final subject = await _subjectOf(entryIds).catchError((Object _) => null);
    // taken back or kept meanwhile: it is not removed after all
    if (!_waiting.containsKey(finish)) return;
    show(
      ToastMessage(
        formatRemoved(entryIds.length),
        undo: _undoOf(step),
        step: step,
        onMissed: finish,
        subject: subject,
      ),
    );
  }

  Future<void> _copyRemoved(List<String> entryIds, HistoryStep step) async {
    try {
      step.before = await edits.copyEntries(entryIds, whole: true);
    } catch (error, stack) {
      logError('entries', 'removal not kept for undo', error, stack);
    }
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
  Future<void> _removeNow(List<String> entryIds, HistoryStep step) async {
    try {
      // as they are now: a sync can have changed them while the toast was up
      await _copyRemoved(entryIds, step);
      await edits.remove(entryIds);
      pending?.settleRemoved(entryIds);
    } catch (error, stack) {
      // not removed after all: the titles come back
      logError('entries', 'remove failed', error, stack);
      hide?.call(entryIds, hidden: false);
      history.drop(step);
      show(
        ToastMessage(
          saveFailedText,
          failed: true,
          subject: await _subjectOf(entryIds).catchError((Object _) => null),
        ),
      );
    }
    onEdited?.call();
  }

  // an edit to an entry whose removal waits on its toast, from Quick search
  // or its page, keeps the entry: the removal is dropped and its titles show
  // again, as the Library shows a row of several titles whole. Returns the
  // titles it brought back
  List<String> _keep(String entryId) {
    final kept = <String>[];
    for (final MapEntry(key: finish, value: step)
        in _waiting.entries.toList()) {
      final entryIds = [...step.after!.keys];
      if (!entryIds.contains(entryId)) continue;
      _waiting.remove(finish);
      history.drop(step);
      hide?.call(entryIds, hidden: false);
      kept.addAll(entryIds);
    }
    return kept;
  }

  Future<void> acceptReview(
    ReviewOffer offer,
    List<EarlierTitle> chosen, {
    EntryStatus status = EntryStatus.completed,
  }) => _answer(offer, () async {
    if (chosen.isEmpty) return;
    final mark = await edits.markEarlier(chosen, status: status);
    _settleMarked(mark);
    onEdited?.call();
    final step = await _record(mark.before, whole: true);
    if (offer.isReminder) return _sayReminderMarked(offer, mark, step, status);
    await _dropKept(offer);
    answerReview(
      ToastMessage(
        formatReviewMarked(mark.applied, status),
        undo: _backToReview(offer, () async {
          if (step != null) await _undoStep(step, quiet: true);
        }),
        step: step,
        newest: history.lastDone,
        rateEntryId: offer.entryId,
        subject: await _subject(offer.entryId),
      ),
    );
  });

  // the reminder is answered whole, so what was left unticked goes with it
  Future<void> _sayReminderMarked(
    ReviewOffer offer,
    EarlierMark mark,
    HistoryStep? step,
    EntryStatus status,
  ) async {
    if (mark.applied > 0) {
      try {
        var dropped = await edits.dropEarlierReminders(offer.entryId);
        step?.along = ({required back}) async => back
            ? await dropped.run()
            : dropped = await edits.dropEarlierReminders(offer.entryId);
      } catch (error, stack) {
        logError('entries', 'reminder not dropped', error, stack);
      }
    }
    answerReview(
      ToastMessage(
        formatReviewMarked(mark.applied, status),
        undo: step == null || mark.applied == 0 ? null : _undoOf(step),
        step: step,
        subject: await _subject(offer.entryId),
      ),
    );
  }

  /// Drops the reminder of earlier titles on the page of [entryId].
  Future<void> dropReminder(String entryId) => _inTurn(() async {
    final subject = await _subject(entryId).catchError((Object _) => null);
    try {
      final dropped = await edits.dropEarlierReminders(entryId);
      show(
        ToastMessage(
          reminderRemovedText,
          undo: () => _inTurn(dropped.run),
          newest: history.lastDone,
          subject: subject,
        ),
      );
    } catch (error, stack) {
      logError('entries', 'reminder not dropped', error, stack);
      show(ToastMessage(saveFailedText, failed: true, subject: subject));
    }
  });

  // only a title off the list is kept for later: one on it has its answer
  Future<UndoEdit?> _saveReminder(ReviewOffer offer) async {
    if (_offers[offer] case final kept?) return kept;
    final titles = [
      for (final title in offer.titles)
        if (title.status == null) title,
    ];
    if (titles.isEmpty) return null;
    Future<UndoEdit> save() => edits.saveEarlierUnmarked(offer.entryId, titles);
    final first = await save();
    var saved = first;
    // a finish taken back has nothing to remind of
    offer.finish?.along = ({required back}) async =>
        back ? await saved.run() : saved = await save();
    return first;
  }

  // keeps a review nobody answered for later; [over] once its toast is gone
  Future<void> _keepOffer(ReviewOffer offer, {bool over = false}) =>
      _inTurn(() async {
        // answered or taken back meanwhile
        if (!_offers.containsKey(offer)) return;
        try {
          _offers[offer] = await _saveReminder(offer);
          if (over) _offers.remove(offer);
        } catch (error, stack) {
          logError('entries', 'review not kept for later', error, stack);
        }
      });

  // a review answered with Mark leaves no reminder
  Future<void> _dropKept(ReviewOffer offer) async {
    final kept = _offers.remove(offer);
    offer.finish?.along = null;
    try {
      await kept?.run();
    } catch (error, stack) {
      logError('entries', 'reminder not dropped', error, stack);
    }
  }

  Future<void> notNow(ReviewOffer offer) => _answer(offer, () async {
    final saved = await _saveReminder(offer);
    _offers.remove(offer);
    answerReview(
      ToastMessage(
        saved == null ? reviewLeftText : reviewSavedForLater,
        undo: _backToReview(offer, () async {
          if (saved != null) await _inTurn(saved.run);
        }),
        newest: history.lastDone,
        rateEntryId: offer.entryId,
        subject: await _subject(offer.entryId),
      ),
    );
  });

  // an answer to a review; one that cannot be saved says so and leaves the
  // review to be opened again
  Future<void> _answer(ReviewOffer offer, Future<void> Function() save) =>
      _inTurn(() async {
        try {
          await save();
        } catch (error, stack) {
          logError('entries', 'review answer failed', error, stack);
          final subject = await _subject(offer.entryId)
              .catchError((Object _) => null);
          if (offer.isReminder) {
            // it is still on the page to open again
            return answerReview(
              ToastMessage(saveFailedText, failed: true, subject: subject),
            );
          }
          answerReview(
            _reviewToast(
              offer,
              text: saveFailedText,
              failed: true,
              subject: subject,
            ),
          );
        }
      });

  Undo _backToReview(ReviewOffer offer, Undo takeBack) => () async {
    await takeBack();
    await _inTurn(() async {
      onEdited?.call();
      show(
        _reviewToast(
          offer,
          rating: await _score(offer.entryId),
          subject: await _subject(offer.entryId),
        ),
      );
    });
  };

  ToastMessage _reviewToast(
    ReviewOffer offer, {
    String? text,
    bool failed = false,
    int? rating,
    ToastSubject? subject,
    String? finishes,
  }) {
    _offers.putIfAbsent(offer, () => null);
    return ToastMessage(
      text ?? EntryStatus.completed.label,
      failed: failed,
      subject: subject,
      undo: offer.undoFinish,
      step: offer.finish,
      review: offer,
      finishes: finishes,
      rateEntryId: offer.entryId,
      rating: rating,
      onMissed: () => _keepOffer(offer, over: true),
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
        await _recorded(entryId, () => edits.setScore(entryId, score));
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
    final HistoryStep? step;
    final ({EntryStatus status, int episodes}) was;
    late final EditResult result;
    try {
      was = await _progress(entryId);
      step = await _recorded(entryId, () async => result = await edit());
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
      await _explainRefusal(entryId, result);
      return result;
    }
    final finished =
        now.status == EntryStatus.completed &&
        was.status != EntryStatus.completed;
    if (finished && await _offerEarlier(entryId, step)) return result;
    if (result != EditResult.done) {
      // the episode went in but the show could not be finished
      await _explainRefusal(entryId, result);
      return result;
    }
    show(
      ToastMessage(
        _describe(was, now),
        undo: step == null ? null : _undoOf(step),
        step: step,
        subject: await _subject(entryId),
        finishes: finished ? entryId : null,
        // the count that went along does not come back with the old status
        kind: was.episodes == now.episodes
            ? ToastKind.confirms
            : ToastKind.news,
      ),
    );
    return result;
  }

  // any other toast takes a refusal's place, so the refusal can be said again
  void show(ToastMessage message) {
    _lastRefusal = null;
    _show(message);
  }

  (String?, EditResult)? _lastRefusal;
  final _clock = Stopwatch()..start();
  var _lastRefusalAt = Duration.zero;

  Future<void> _explainRefusal(String? entryId, EditResult result) async {
    final reason = formatRefusal(result);
    if (reason == null) return;
    final now = _clock.elapsed;
    // a held key presses again and again: a title's reason is said once while
    // its toast is up
    if ((entryId, result) == _lastRefusal &&
        now - _lastRefusalAt < Tokens.toastMessageTime) {
      return;
    }
    _lastRefusal = (entryId, result);
    _lastRefusalAt = now;
    final subject = entryId == null
        ? null
        : await _subject(entryId).catchError((Object _) => null);
    _show(ToastMessage(reason, subject: subject, kind: ToastKind.refusal));
  }

  // titles marked or added show at once, before anything else is read
  void _settleMarked(EarlierMark mark) {
    for (final MapEntry(key: malId, value: saved) in mark.saved.entries) {
      pending?.settle(saved, malId: malId);
    }
  }

  Future<bool> _offerEarlier(String entryId, HistoryStep? finish) async {
    final language = await readTitleLanguage(databases.record);
    final titles = await findEarlierTitles(databases, entryId, language);
    if (titles.isEmpty) return false;
    if (await edits.readAutoMarkEarlier()) {
      final marked = await edits.markEarlier(titles);
      _settleMarked(marked);
      onEdited?.call();
      // one edit with the finish: one Undo takes back both
      if (finish != null) await _extend(finish, marked.before);
      final subject = await _subject(entryId);
      show(
        ToastMessage(
          formatAutoMarked(titles.length),
          subject: subject,
          undo: finish == null ? null : _undoOf(finish),
          step: finish,
        ),
      );
      return true;
    }
    show(
      _reviewToast(
        ReviewOffer(
          entryId: entryId,
          titles: titles,
          undoFinish: finish == null ? null : _undoOf(finish),
          finish: finish,
        ),
        subject: await _subject(entryId),
        finishes: entryId,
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

  // a save that failed: its press is already taken back. [step] is what an
  // earlier save of the same run did
  Future<void> _explainFailure(String entryId, {HistoryStep? step}) async =>
      show(
        ToastMessage(
          saveFailedText,
          failed: true,
          undo: step == null ? null : _undoOf(step),
          step: step,
          subject: await _subject(entryId).catchError((Object _) => null),
          kind: ToastKind.refusal,
        ),
      );

  String _describe(
    ({EntryStatus status, int episodes}) was,
    ({EntryStatus status, int episodes}) now,
  ) => was.status == now.status
      ? formatEpisodeAdded(now.episodes)
      : now.status.label;

  Future<void> _extend(HistoryStep step, EntryCopies marked) async {
    final before = {...marked, ...step.before!};
    try {
      step.after = await edits.copyEntries([...before.keys], whole: true);
      step.before = before;
    } catch (error, stack) {
      logError('entries', 'marks not kept for undo', error, stack);
    }
  }

  /// Takes back the newest edit still in the history, if any.
  Future<void> undoLast() async {
    if (history.lastDone case final step?) await _undoStep(step);
  }

  /// Takes back what completed the entry, whatever was edited since. One that
  /// another device completed goes back to Watching.
  Future<void> undoFinish(String entryId) async {
    // a press still on its way counts too
    try {
      await _bursts[entryId];
    } catch (_) {
      // it was told where it was pressed
    }
    await _inTurn(() async {});
    final live = _live[entryId];
    final step = live?.status == EntryStatus.completed
        ? live!.step
        : history.findFinish(entryId);
    if (step != null) return _undoStep(step);
    await setStatus(entryId, EntryStatus.watching);
  }

  /// Does the edit taken back last again, if any.
  Future<void> redoLast() async {
    if (history.lastUndone case final step?) await _redoStep(step);
  }

  Undo _undoOf(HistoryStep step) =>
      () => _undoStep(step);

  // [quiet] when another toast says what came of it
  Future<void> _undoStep(HistoryStep step, {bool quiet = false}) async {
    // moved before anything is awaited, so a second press takes the next one
    if (!history.undo(step)) return;
    final HistoryStep(:cancel, :finish, onUndone: then) = step;
    step
      ..cancel = null
      ..finish = null;
    if (cancel?.call() ?? false) {
      // a removal taken back in time: Redo needs to know what it removes
      if (step.before == null) {
        await _copyRemoved([...step.after!.keys], step);
      }
      if (!quiet && then == null) await _sayCancelled(step);
    } else {
      // with nothing to finish it takes its turn at once, ahead of any press
      // made after it
      if (finish != null) await finish();
      await _putBack(step, back: true, quiet: quiet || then != null);
    }
    await then?.call();
  }

  Future<void> _redoStep(HistoryStep step) async {
    if (!history.redo(step)) return;
    final repeat = step.repeat;
    if (repeat == null) return _putBack(step, back: false);
    step.repeat = null;
    await _inTurn(() async {
      final entryIds = [...step.before!.keys];
      try {
        keepRows?.call(entryIds);
        step.before = await edits.copyEntries(entryIds);
        await repeat();
        step.after = await edits.copyEntries(entryIds);
      } catch (error, stack) {
        logError('entries', 'redo failed', error, stack);
        history.drop(step);
        show(ToastMessage(saveFailedText, failed: true));
        return;
      }
      if (!_isChange(step.before, step.after)) {
        history.drop(step);
        show(ToastMessage(changedSinceText));
        return;
      }
      onEdited?.call();
      for (final entryId in entryIds) {
        pending?.settle(step.after![entryId]!.entry);
      }
      light?.call(entryIds, returned: false);
      await _sayPutBack(step, entryIds, back: false);
    });
  }

  // puts the step's entries back to what they were before it, or after it
  Future<void> _putBack(
    HistoryStep step, {
    required bool back,
    bool quiet = false,
  }) => _inTurn(() async {
    final before = step.before;
    final after = step.after;
    // its save failed: there is nothing to take back
    if (before == null || after == null) return history.drop(step);
    final entryIds = findChangedEntries(before, after);
    final subject = await _subjectOf(entryIds).catchError((Object _) => null);
    final PutBack done;
    try {
      keepRows?.call(entryIds);
      done = back
          ? await edits.putBack(after, before)
          : await edits.putBack(before, after);
    } catch (error, stack) {
      logError('entries', back ? 'undo failed' : 'redo failed', error, stack);
      // still there to try again
      back ? history.redo(step) : history.undo(step);
      show(ToastMessage(saveFailedText, failed: true, subject: subject));
      return;
    }
    if (done.isEmpty) {
      history.drop(step);
      if (!quiet) show(ToastMessage(changedSinceText, subject: subject));
      return;
    }
    history.rename(done.renamed);
    try {
      await step.along?.call(back: back);
    } catch (error, stack) {
      logError('entries', 'reminder not followed', error, stack);
    }
    // its review went with the finish
    if (back) _offers.removeWhere((offer, _) => offer.finish == step);
    onEdited?.call();
    if (done.removed.isNotEmpty) pending?.settleRemoved(done.removed);
    for (final (:entry, :malId) in done.saved) {
      pending?.settle(entry, malId: malId);
    }
    final present = [
      for (final (:entry, malId: _) in done.saved) entry.entryId,
    ];
    if (present.isNotEmpty) {
      light?.call(present, returned: done.renamed.isNotEmpty);
    }
    if (quiet) return;
    await _sayPutBack(
      step,
      [...present, ...done.removed],
      back: back,
      subject: subject,
    );
  });

  // [entryIds] are the ones it changed
  Future<void> _sayPutBack(
    HistoryStep step,
    List<String> entryIds, {
    required bool back,
    ToastSubject? subject,
  }) async {
    final from = back ? step.after! : step.before!;
    final to = back ? step.before! : step.after!;
    final entryId = entryIds.first;
    show(
      ToastMessage(
        entryIds.length > 1
            ? formatManyPutBack(entryIds.length, back: back)
            : formatPutBack(from[entryId], to[entryId], back: back),
        undo: back ? null : _undoOf(step),
        step: back ? null : step,
        redo: back ? () => _redoStep(step) : null,
        kind: ToastKind.undone,
        subject:
            subject ??
            await _subjectOf(entryIds).catchError((Object _) => null),
      ),
    );
  }

  // taken back before anything was saved
  Future<void> _sayCancelled(HistoryStep step) async {
    final entryIds = [...(step.before ?? step.after)!.keys];
    light?.call(entryIds, returned: false);
    show(
      ToastMessage(
        step.backText ?? formatBackOnList(entryIds.length),
        redo: () => _redoStep(step),
        subject: await _subjectOf(entryIds).catchError((Object _) => null),
        kind: ToastKind.undone,
      ),
    );
  }
}
