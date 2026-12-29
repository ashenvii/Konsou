import '../icons/app_icons.dart';
import '../icons/icon_def.dart';
import '../library/entry_status.dart';

/// The picture that tells [status] apart.
IconDef getStatusIcon(EntryStatus status) => switch (status) {
  EntryStatus.watching => AppIcons.watching,
  EntryStatus.planned => AppIcons.planned,
  EntryStatus.completed => AppIcons.check,
  EntryStatus.onHold => AppIcons.onHold,
  EntryStatus.dropped => AppIcons.dropped,
  EntryStatus.rewatching => AppIcons.rewatching,
};
