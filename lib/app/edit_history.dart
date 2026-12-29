import '../library/entry_copies.dart';
import '../library/entry_status.dart';

/// One edit the history can take back and do again.
class HistoryStep {
  HistoryStep({this.before, this.after});

  /// The entries before and after it. Null until it is saved.
  EntryCopies? before;
  EntryCopies? after;

  /// Saves what of it still waits.
  Future<void> Function()? finish;

  /// Takes it back while none of it is saved. False once some is.
  bool Function()? cancel;

  /// Does it again when it was taken back before it was saved.
  Future<void> Function()? repeat;

  /// What taking it back says when there are no copies to tell it from.
  String? backText;

  /// Follows its entries, once they are put back or changed again.
  Future<void> Function({required bool back})? along;

  /// Runs once it is taken back.
  Future<void> Function()? onUndone;
}

/// The edits made since the app started, for Undo and Redo. Never saved.
class EditHistory {
  /// How many edits back Undo goes (owner, 2026-12-22).
  static const most = 50;

  final _done = <HistoryStep>[];
  final _undone = <HistoryStep>[];

  // the id each entry came back under, by the one it had
  final _newIds = <String, String>{};

  HistoryStep? get lastDone => _done.lastOrNull;
  HistoryStep? get lastUndone => _undone.lastOrNull;

  /// A new edit: nothing taken back before it can be done again.
  void add(HistoryStep step) {
    _undone.clear();
    _done.add(step);
    if (_done.length > most) _done.removeAt(0);
  }

  /// The newest edit that completed the entry, null when none here did.
  HistoryStep? findFinish(String entryId) {
    bool isCompleted(EntryCopies? copies) =>
        copies?[entryId]?.entry.status == EntryStatus.completed.value;
    for (final step in _done.reversed) {
      if (isCompleted(step.after) && !isCompleted(step.before)) return step;
    }
    return null;
  }

  void drop(HistoryStep step) {
    _done.remove(step);
    _undone.remove(step);
  }

  /// Moves [step] to the ones taken back. False when it is there already.
  bool undo(HistoryStep step) {
    if (!_done.remove(step)) return false;
    _undone.add(step);
    return true;
  }

  /// Moves [step] back among the edits made. False when it is there already.
  bool redo(HistoryStep step) {
    if (!_undone.remove(step)) return false;
    _done.add(step);
    return true;
  }

  /// The id the entry goes by now, for a page opened under the one it had
  /// before it was removed and came back.
  String findCurrentId(String entryId) {
    var id = entryId;
    for (String? next = id; next != null; next = _newIds[next]) {
      id = next;
    }
    return id;
  }

  /// Every step follows an entry that came back under a new id.
  void rename(Map<String, String> ids) {
    if (ids.isEmpty) return;
    _newIds.addAll(ids);
    EntryCopies? follow(EntryCopies? copies) => copies == null
        ? null
        : {
            for (final MapEntry(:key, :value) in copies.entries)
              ids[key] ?? key: value?.follow(ids),
          };
    for (final step in [..._done, ..._undone]) {
      step
        ..before = follow(step.before)
        ..after = follow(step.after);
    }
  }
}
