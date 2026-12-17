import 'package:flutter/widgets.dart';

import '../../app/detail_providers.dart';
import '../../app/entry_actions.dart';
import '../../components/app_menu.dart';

/// The entry's "Wrong title" row, shared by the entry bar's ... menu and the
/// Your entry sheet: it unlinks the entry from its page, looks for the right
/// one, and runs [onUnlinked] as soon as the page is let go of. [then] wraps
/// what the row does, as the sheet saves first. Null when nothing can be
/// linked.
MenuEntry? buildWrongTitleEntry(
  PageLinking? linking,
  String entryId, {
  required VoidCallback onUnlinked,
  VoidCallback Function(VoidCallback action)? then,
}) {
  if (linking == null) return null;
  void unlink() => linking.replaceWrongTitle(entryId, onUnlinked: onUnlinked);
  return MenuEntry(
    label: 'Wrong title',
    onPressed: then == null ? unlink : then(unlink),
  );
}

/// The entry's "Remove from list" row: goes at once, Undo on the toast.
/// [actions] is read when the row is pressed.
MenuEntry removeEntry(
  EntryActions Function() actions,
  String entryId, {
  bool hairlineAbove = true,
  VoidCallback? before,
}) => MenuEntry(
  label: 'Remove from list',
  destructive: true,
  hairlineAbove: hairlineAbove,
  onPressed: () {
    before?.call();
    actions().removeWithUndo([entryId]);
  },
);
