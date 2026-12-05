import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../library/entry_status.dart';
import '../library/library_row.dart';
import 'entry_actions.dart';
import 'library_providers.dart';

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
List<LibraryRow> withPatches(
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

/// Hands [EntryActions] the overrides, and lets one go once the Library has
/// read what was saved.
class PendingOverrides implements PendingEdits {
  PendingOverrides(this._ref);

  final Ref _ref;

  EntryOverrides get _overrides => _ref.read(entryOverridesProvider.notifier);

  @override
  int show(String entryId, EntryStatus status, int episodes) =>
      _overrides.set(entryId, status, episodes);

  @override
  void drop(String entryId) => _overrides.clear(entryId);

  @override
  Future<void> settle(String entryId, int serial) async {
    try {
      await _ref.read(libraryRowsProvider.future);
    } catch (_) {
      // the patch goes either way: the saved copy is what is true
    }
    if (_ref.mounted) _overrides.clear(entryId, serial: serial);
  }
}
