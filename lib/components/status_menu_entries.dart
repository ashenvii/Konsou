import 'package:flutter/foundation.dart' show ValueChanged;

import '../library/entry_status.dart';
import 'app_menu.dart';

/// The status rows of the Library's menu, in its order and groups. A locked
/// status stays in the list; picking it explains why.
List<MenuEntry> buildStatusMenuEntries({
  EntryStatus? current,
  required ValueChanged<EntryStatus> onPick,
}) => [
  for (final status in pickableStatuses)
    MenuEntry(
      label: status.label,
      selected: status == current,
      hairlineAbove: status == EntryStatus.onHold,
      onPressed: () => onPick(status),
    ),
];
