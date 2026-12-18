import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../data/record_database.dart' show Entry;
import '../detail/watch_order.dart';
import '../library/entry_status.dart';
import '../library/library_row.dart';
import 'entry_actions.dart';
import 'library_providers.dart';
import 'shown_entries.dart';

part 'entry_overrides.g.dart';

/// An edit as the screens show it before it is saved: the status and episode
/// count an entry will have. [serial] tells one press from the next.
class EntryPatch {
  const EntryPatch(this.status, this.episodes, this.serial);

  final EntryStatus status;
  final int episodes;
  final int serial;
}

/// The edits made and not yet saved and reloaded, by entry. Screens read an
/// entry through its patch, so a press shows at once and the saved copy
/// replaces it when it arrives.
@Riverpod(keepAlive: true)
class EntryOverrides extends _$EntryOverrides {
  var _serial = 0;

  @override
  Map<String, EntryPatch> build() => {};

  // screens that keep their own copy of entries, such as Quick search
  final _rereads = <Future<void> Function(String entryId)>{};

  /// Has [reread] read an entry again once its edit is saved, before its
  /// patch is let go, so a screen with its own copy never shows the old
  /// count in between. Gives back what takes it off.
  void Function() addReread(Future<void> Function(String entryId) reread) {
    _rereads.add(reread);
    return () => _rereads.remove(reread);
  }

  /// Every screen with its own copy reads [entryId] again.
  Future<void> reread(String entryId) =>
      Future.wait([for (final reread in _rereads) reread(entryId)]);

  /// Shows [status] and [episodes] for the entry; the serial it gets is
  /// given back to [clear].
  int set(String entryId, EntryStatus status, int episodes) {
    final serial = ++_serial;
    state = {...state, entryId: EntryPatch(status, episodes, serial)};
    return serial;
  }

  /// Lets go of the entry's patch, unless a later press has replaced the one
  /// with [serial].
  void clear(String entryId, {int? serial}) {
    final patch = state[entryId];
    if (patch == null || (serial != null && patch.serial != serial)) return;
    state = {...state}..remove(entryId);
  }
}

/// [rows] with the patches shown on the rows they belong to.
List<LibraryRow> mergePatches(
  List<LibraryRow> rows,
  Map<String, EntryPatch> patches,
) {
  if (patches.isEmpty) return rows;
  return [
    for (final row in rows)
      if (patches[row.entryId] case final patch?)
        row.withProgress(patch.status, patch.episodes)
      else
        row,
  ];
}

/// [order] with the patches shown on the titles they belong to.
WatchOrder mergeOrderPatches(
  WatchOrder order,
  Map<String, EntryPatch> patches,
) {
  if (patches.isEmpty) return order;
  return WatchOrder([
    for (final row in order.rows)
      if (patches[row.entryId] case final patch?)
        row.withProgress(patch.status, patch.episodes)
      else
        row,
  ], order.sequels);
}

/// Hands [EntryActions] the shown entries and the overrides, and lets an
/// override go once the Library has read what was saved.
class PendingOverrides implements PendingEdits {
  PendingOverrides(this._ref);

  final Ref _ref;

  // each entry's newest press, with the override shown for it
  final _patches = <String, ({int serial, int patch})>{};

  EntryOverrides get _overrides => _ref.read(entryOverridesProvider.notifier);

  ShownEntry get _shown => _ref.read(shownEntryProvider.notifier);

  @override
  int show(String entryId, EntryStatus status, int episodes) {
    final serial = _shown.press(entryId, status, episodes);
    _patches[entryId] = (
      serial: serial,
      patch: _overrides.set(entryId, status, episodes),
    );
    return serial;
  }

  @override
  int showScore(String entryId, int? score) =>
      _shown.pressScore(entryId, score);

  @override
  void drop(String entryId, int serial) {
    _shown.drop(entryId, serial);
    final patch = _patches[entryId];
    if (patch?.serial != serial) return;
    _patches.remove(entryId);
    _overrides.clear(entryId, serial: patch!.patch);
  }

  @override
  void settleRemoved(List<String> entryIds) => _shown.forget(entryIds);

  @override
  Future<void> settle(Entry saved, {int? serial, int? malId}) async {
    _shown.write(saved, serial: serial, malId: malId);
    if (serial == null) return;
    final entryId = saved.entryId;
    final patch = _patches[entryId];
    final mine = patch?.serial == serial;
    if (mine) _patches.remove(entryId);
    try {
      await _ref.read(libraryRowsProvider.future);
      if (_ref.mounted) await _overrides.reread(entryId);
    } catch (_) {
      // the patch goes either way: the saved copy is what is true
    }
    if (mine && _ref.mounted) _overrides.clear(entryId, serial: patch!.patch);
  }
}
