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

/// The Library's keys: a row's menu, the filters, Display, status 1 to 5, +1,
/// the next view and letter jumps. While anything is open over the page they
/// wait, but for the ones that close a sheet of filters or swap the filters
/// and Display.
KeyEventResult handleLibraryKey(WidgetRef ref, KeyEvent event) {
  if (event is! KeyDownEvent) return KeyEventResult.ignored;
  if (isTyping()) return KeyEventResult.ignored;
  final focusContext = FocusManager.instance.primaryFocus?.context;
  final keys = HardwareKeyboard.instance;
  final key = event.logicalKey;

  final filterOpen = ref.read(libraryFilterOpenProvider);
  final toggleFilter = key == LogicalKeyboardKey.keyF && keys.isShiftPressed;
  final openDisplay = key == LogicalKeyboardKey.keyV && keys.isShiftPressed;
  if (OpenLayer.isAnyOpen) {
    final inDisplay =
        focusContext?.findAncestorWidgetOfExactType<LibraryDisplayKey>() !=
        null;
    // beside the page the filters are no layer: what is open is over them
    final inSheet = filterOpen && hasFilterSheet(ref.context);
    final ownKey =
        toggleFilter || openDisplay || key == LogicalKeyboardKey.escape;
    if (!(ownKey && (inSheet || inDisplay))) return KeyEventResult.ignored;
  }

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
  final sort = ref.read(librarySortChoiceProvider).value;
  if (RegExp(r'^[A-Z]$').hasMatch(letter) && sort != null && isLettered(sort)) {
    ref.read(libraryLetterJumpProvider.notifier).to(letter);
    return KeyEventResult.handled;
  }
  if (key == LogicalKeyboardKey.keyV) {
    final layout = ref.read(libraryLayoutChoiceProvider).value;
    if (layout == null) return KeyEventResult.ignored;
    ref.read(libraryLayoutChoiceProvider.notifier).select(layout.next);
    return KeyEventResult.handled;
  }
  final status = _statusFor(key);
  final addEpisode =
      key == LogicalKeyboardKey.numpadAdd ||
      (key == LogicalKeyboardKey.equal && keys.isShiftPressed);
  if (status == null && !addEpisode) return KeyEventResult.ignored;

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
