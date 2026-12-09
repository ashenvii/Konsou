import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../library/entry_status.dart';
import '../../library/library_view.dart';
import 'edit_entry.dart';
import 'quick_panel.dart';
import 'row_marker.dart';
import 'status_keys.dart';

/// The Library's keys: a row's menu, the filter bar, Display, status 1 to 4,
/// +1 and letter jumps.
KeyEventResult handleLibraryKey(WidgetRef ref, KeyEvent event) {
  if (event is! KeyDownEvent) return KeyEventResult.ignored;
  final focusContext = FocusManager.instance.primaryFocus?.context;
  if (focusContext?.findAncestorWidgetOfExactType<EditableText>() != null) {
    return KeyEventResult.ignored;
  }
  final keys = HardwareKeyboard.instance;
  final key = event.logicalKey;

  final menuKey =
      key == LogicalKeyboardKey.contextMenu ||
      (key == LogicalKeyboardKey.f10 && keys.isShiftPressed);
  if (menuKey) {
    final marker = RowMarker.ofFocus();
    if (marker == null) return KeyEventResult.ignored;
    marker.openMenu();
    return KeyEventResult.handled;
  }

  if (keys.isControlPressed || keys.isAltPressed || keys.isMetaPressed) {
    return KeyEventResult.ignored;
  }
  // Escape closes the filter bar; an open dropdown takes it first
  if (key == LogicalKeyboardKey.escape &&
      ref.read(libraryFilterBarOpenProvider)) {
    ref.read(libraryFilterBarOpenProvider.notifier).close();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyF && keys.isShiftPressed) {
    ref.read(libraryFilterBarOpenProvider.notifier).toggle();
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyV && keys.isShiftPressed) {
    ref.read(libraryDisplayRequestProvider.notifier).open();
    return KeyEventResult.handled;
  }
  // a letter jumps to its heading under a Name sort
  final letter = key.keyLabel.length == 1 ? key.keyLabel.toUpperCase() : '';
  final sort = ref.read(librarySortChoiceProvider).value;
  if (RegExp(r'^[A-Z]$').hasMatch(letter) && sort != null && isLettered(sort)) {
    ref.read(libraryLetterJumpProvider.notifier).to(letter);
    return KeyEventResult.handled;
  }
  final status = _statusFor(key);
  final addEpisode =
      key == LogicalKeyboardKey.numpadAdd ||
      (key == LogicalKeyboardKey.equal && keys.isShiftPressed);
  if (status == null && !addEpisode) return KeyEventResult.ignored;
  // inside the open panel + is the panel's own, never a second edit of its row
  var inPanel = false;
  focusContext?.visitAncestorElements((e) {
    if (e.widget is QuickPanel) inPanel = true;
    return !inPanel;
  });
  if (addEpisode && inPanel) return KeyEventResult.ignored;

  final entryId =
      ref.read(libraryHoveredRowProvider) ?? RowMarker.ofFocus()?.entryId;
  if (entryId == null) return KeyEventResult.ignored;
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
