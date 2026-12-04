import 'package:flutter/foundation.dart' show VoidCallback;

import '../data/databases.dart';
import '../data/record_database.dart' show Entry;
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

/// Entry edits as screens call them, with the toast, undo and review after.
class EntryActions {
  EntryActions({
    required this.databases,
    required this.edits,
    required this.show,
    required this.answerReview,
    this.onEdited,
    this.hide,
  });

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

  Future<EditResult> setStatus(String entryId, EntryStatus target) =>
      _run(entryId, () => edits.setStatus(entryId, target));

  Future<EditResult> addEpisode(String entryId) =>
      _run(entryId, () => edits.addEpisode(entryId));

  Future<EditResult> removeEpisode(String entryId) =>
      _run(entryId, () => edits.removeEpisode(entryId));

  Future<EditResult> setEpisodes(String entryId, int count) =>
      _run(entryId, () => edits.setEpisodes(entryId, count));

  Future<EditResult> uncheck(String entryId) =>
      _run(entryId, () => edits.uncheck(entryId));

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
    onEdited?.call();
    final added = await readEntryOnPage(databases, title.malId);
    if (added == null) return;
    if (added.status == EntryStatus.completed &&
        await _offerEarlier(added.entryId, mark.undo)) {
      return;
    }
    // a lock the caller could not see leaves it Planned, and the toast says so
    show(
      ToastMessage(
        addedAs(added.status),
        undo: _undoable(mark.undo.run),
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
    onEdited?.call();
    show(ToastMessage(removed(entryIds.length), subject: subject));
  });

  /// Takes [entryIds] out of the Library at once, with Undo on the toast.
  /// They are removed for good only when the toast goes without Undo, or the
  /// app closes ([finishRemovals]), so sync never hears of a removal that is
  /// taken back. Done once the toast is up.
  Future<void> removeWithUndo(List<String> entryIds) async {
    // a removal leaves the waiting set once, by Undo, an edit or finishing
    Future<void> finish() async {
      if (_waiting.remove(finish) == null) return;
      await _inTurn(() async {
        try {
          await edits.remove(entryIds);
        } catch (error, stack) {
          // not removed after all: the titles come back
          logError('entries', 'remove failed', error, stack);
          hide?.call(entryIds, hidden: false);
        }
        onEdited?.call();
      });
    }

    hide?.call(entryIds, hidden: true);
    _waiting[finish] = entryIds;
    // hidden at once; the toast follows once its title is read, and says
    // only what happened if it cannot be read
    final subject = await _subjectOf(entryIds).catchError((Object _) => null);
    show(
      ToastMessage(
        removed(entryIds.length),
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

  // an edit to an entry whose removal waits on its toast, from Quick search
  // or its page, keeps the entry: the removal is dropped and it shows again
  void _keep(String entryId) {
    for (final MapEntry(key: finish, value: entryIds) in [
      ..._waiting.entries,
    ]) {
      if (!entryIds.contains(entryId)) continue;
      _waiting.remove(finish);
      hide?.call(entryIds, hidden: false);
    }
  }

  Future<void> acceptReview(
    ReviewOffer offer,
    List<EarlierTitle> chosen, {
    EntryStatus status = EntryStatus.completed,
  }) => _inTurn(() async {
    if (chosen.isEmpty) return;
    final mark = await edits.markEarlier(chosen, status: status);
    onEdited?.call();
    answerReview(
      ToastMessage(
        reviewMarkedAs(mark.applied, status),
        undo: _backToReview(offer, mark.undo.run),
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
      reviewOffered(offer.titles.length),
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

  Future<void> rate(String entryId, int? score) {
    _keep(entryId);
    return _inTurn(() async {
      await edits.setScore(entryId, score);
      onEdited?.call();
    });
  }

  // one edit at a time, so two quick presses never read the same old count
  var _turn = Future<void>.value();

  Future<T> _inTurn<T>(Future<T> Function() action) {
    final result = _turn.then((_) => action());
    _turn = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<EditResult> _run(String entryId, Future<EditResult> Function() edit) {
    _keep(entryId);
    return _inTurn(() => _runNow(entryId, edit));
  }

  Future<EditResult> _runNow(
    String entryId,
    Future<EditResult> Function() edit,
  ) async {
    final before = await edits.snapshot([entryId]);
    final was = await _progress(entryId);
    final result = await edit();
    final now = await _progress(entryId);
    onEdited?.call();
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
        undo: _undoable(before.run),
        subject: await _subject(entryId),
      ),
    );
    return result;
  }

  void _explainRefusal(EditResult result) {
    final reason = refusal(result);
    if (reason != null) show(ToastMessage(reason));
  }

  Future<bool> _offerEarlier(String entryId, UndoEdit finish) async {
    final language = await readTitleLanguage(databases.record);
    final titles = await findEarlierTitles(databases, entryId, language);
    if (titles.isEmpty) return false;
    if (await edits.readAutoMarkEarlier()) {
      final marked = await edits.markEarlier(titles);
      onEdited?.call();
      final subject = await _subject(entryId);
      show(
        ToastMessage(
          autoMarked(titles.length),
          subject: subject,
          undo: _undoable(() async {
            await marked.undo.run();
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

  Future<({EntryStatus status, int episodes})> _progress(String entryId) async {
    final entry = (await _entry(entryId))!;
    return (
      status: EntryStatus.parse(entry.status),
      episodes: entry.episodesWatched,
    );
  }

  String _describe(
    ({EntryStatus status, int episodes}) was,
    ({EntryStatus status, int episodes}) now,
  ) => was.status == now.status ? episodeAdded(now.episodes) : now.status.label;

  Undo _undoable(Undo run) =>
      () => _inTurn(() async {
        await run();
        onEdited?.call();
      });
}
