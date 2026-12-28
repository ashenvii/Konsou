import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/is_typing.dart';
import '../../components/open_layer.dart';
import '../../library/entry_status.dart';
import '../../library/library_view.dart';
import 'edit_entry.dart';
import 'library_display_key.dart';
import 'library_filters.dart';
import 'quick_panel.dart';
import 'row_marker.dart';
import 'status_keys.dart';

/// The Library's own keys: the filters, Display, the next view and letter
/// jumps. While anything is open over the page they wait, but for the ones
/// that close a sheet of filters or swap the filters and Display.
KeyEventResult handleLibraryKey(WidgetRef ref, KeyEvent event) {
  if (event is! KeyDownEvent) return KeyEventResult.ignored;
  if (isTyping()) return KeyEventResult.ignored;
  final keys = HardwareKeyboard.instance;
  final key = event.logicalKey;

  final filterOpen = ref.read(libraryFilterOpenProvider);
  final toggleFilter = key == LogicalKeyboardKey.keyF && keys.isShiftPressed;
  final openDisplay = key == LogicalKeyboardKey.keyV && keys.isShiftPressed;
  if (OpenLayer.isAnyOpen) {
    // beside the page the filters are no layer: what is open is over them
    final inSheet = filterOpen && hasFilterSheet(ref.context);
    final ownKey =
        toggleFilter || openDisplay || key == LogicalKeyboardKey.escape;
    if (!(ownKey && (inSheet || LibraryDisplayKey.isOpen))) {
      return KeyEventResult.ignored;
    }
  }

  if (keys.isControlPressed || keys.isAltPressed || keys.isMetaPressed) {
    return KeyEventResult.ignored;
  }
  // Escape closes the filters; a name being typed in it takes it first
  if (key == LogicalKeyboardKey.escape && filterOpen) {
    ref.read(libraryFilterOpenProvider.notifier).close();
    return KeyEventResult.handled;
  }
  if (toggleFilter) {
    ref.read(libraryFilterOpenProvider.notifier).toggle();
    return KeyEventResult.handled;
  }
  if (openDisplay) {
    ref.read(libraryDisplayRequestProvider.notifier).open();
    return KeyEventResult.handled;
  }
  // a letter jumps to its heading under a Name sort
  final letter = key.keyLabel.length == 1 ? key.keyLabel.toUpperCase() : '';
  final sort = ref.read(librarySortProvider);
  if (RegExp(r'^[A-Z]$').hasMatch(letter) && isLettered(sort)) {
    ref.read(libraryLetterJumpProvider.notifier).to(letter);
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyV) {
    final layout = ref.read(libraryLayoutChoiceProvider).value;
    if (layout == null) return KeyEventResult.ignored;
    ref.read(libraryLayoutChoiceProvider.notifier).select(layout.next);
    return KeyEventResult.handled;
  }
  return KeyEventResult.ignored;
}

/// The keys of the title under the pointer, or of the one the keyboard is on,
/// on every page that lists titles: its menu, status 1 to 5 and +1. They wait
/// while anything is open over the page. A title not on the list is put on it
/// by a status; it has no episodes to add to.
KeyEventResult handleRowKey(WidgetRef ref, KeyEvent event) {
  if (event is! KeyDownEvent || OpenLayer.isAnyOpen || isTyping()) {
    return KeyEventResult.ignored;
  }
  final keys = HardwareKeyboard.instance;
  final key = event.logicalKey;
  final focused = RowMarker.ofFocus();
  if (key == LogicalKeyboardKey.contextMenu ||
      (key == LogicalKeyboardKey.f10 && keys.isShiftPressed)) {
    if (focused == null) return KeyEventResult.ignored;
    focused.openMenu();
    return KeyEventResult.handled;
  }
  if (keys.isControlPressed || keys.isAltPressed || keys.isMetaPressed) {
    return KeyEventResult.ignored;
  }
  final status = _statusFor(key);
  final addEpisode =
      key == LogicalKeyboardKey.numpadAdd ||
      (key == LogicalKeyboardKey.equal && keys.isShiftPressed);
  if (status == null && !addEpisode) return KeyEventResult.ignored;

  final hovered = ref.read(libraryHoveredRowProvider);
  final entryId = hovered ?? focused?.entryId;
  if (entryId == null) return KeyEventResult.ignored;
  final add = hovered == null
      ? focused?.onAdd
      : ref.read(libraryHoveredRowProvider.notifier).onAdd;
  if (add != null) {
    if (status == null) return KeyEventResult.ignored;
    add(status);
    return KeyEventResult.handled;
  }
  editEntry(
    ref.read,
    entryId,
    (actions) => status != null
        ? actions.setStatus(entryId, status)
        : actions.addEpisode(entryId),
  );
  return KeyEventResult.handled;
}

EntryStatus? _statusFor(LogicalKeyboardKey key) {
  final digit = digitKeys.indexOf(key);
  final index = digit >= 0 ? digit : numpadKeys.indexOf(key);
  return index < 0 ? null : QuickPanel.keyed[index];
}
