import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/detail_providers.dart';
import '../../app/library_providers.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/fading_portal.dart';
import '../../components/icon_square_button.dart';
import '../../design/tokens.dart';
import '../../detail/title_entry.dart';
import '../../icons/app_icons.dart';
import 'your_entry_sheet.dart';

/// ⋯ beside the status on the Detail top, for a title on the list: Edit
/// entry opens [YourEntrySheet], then Wrong title, then Remove from list in
/// red, which goes at once with Undo on the toast.
class EntryMoreKey extends ConsumerStatefulWidget {
  const EntryMoreKey({
    super.key,
    required this.entry,
    required this.onUnlinked,
  });

  final TitleEntry entry;

  /// "Wrong title" took the entry off this page: show its page picker.
  final VoidCallback onUnlinked;

  @override
  ConsumerState<EntryMoreKey> createState() => _EntryMoreKeyState();
}

class _EntryMoreKeyState extends ConsumerState<EntryMoreKey>
    with FadingPortalOwner {
  @override
  Widget build(BuildContext context) {
    final entry = widget.entry;
    final linking = ref.watch(pageLinkingProvider);
    final id = entry.entryId;
    return FadingPortal(
      controller: portal,
      visible: portalOpen,
      overlay: (context) => YourEntrySheet(
        entry: entry,
        onClose: closePortal,
        onUnlinked: widget.onUnlinked,
      ),
      child: AppPopover(
        gap: Tokens.space1,
        builder: (context, handle) => IconSquareButton(
          icon: AppIcons.moreAcross,
          label: 'More',
          selected: handle.isOpen,
          flat: true,
          onPressed: handle.open,
        ),
        popoverBuilder: (context, handle) => AppMenu(
          entries: [
            MenuEntry(label: 'Edit entry', onPressed: openPortal),
            if (!entry.isNotLinked && linking != null)
              MenuEntry(
                label: 'Wrong title',
                onPressed: () => linking.replaceWrongTitle(
                  id,
                  onUnlinked: widget.onUnlinked,
                ),
              ),
            MenuEntry(
              label: 'Remove from list',
              destructive: true,
              dividerAbove: true,
              onPressed: () =>
                  ref.read(entryActionsProvider).removeWithUndo([id]),
            ),
          ].map((entry) => entry.thenRun(handle.close)).toList(),
        ),
      ),
    );
  }
}
