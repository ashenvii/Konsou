import 'package:flutter/widgets.dart';

import '../design/tokens.dart';
import '../icons/app_icon.dart';
import '../icons/app_icons.dart';
import '../icons/icon_def.dart';
import '../library/entry_status.dart';

/// The picture that tells a status apart. Every status is an icon in ink but
/// Completed, whose check is live green.
class StatusMark extends StatelessWidget {
  const StatusMark(
    this.status, {
    super.key,
    this._color,
    this.green = true,
    this.size = Tokens.iconSize,
  });

  final EntryStatus status;

  /// The ink for every status but Completed.
  Color get color => _color ?? Tokens.ink;
  final Color? _color;

  /// Off for a Completed that is not the whole story, such as a franchise with
  /// a season left: the check is drawn in the quieter ink.
  final bool green;

  final double size;

  static IconDef iconFor(EntryStatus status) => switch (status) {
    EntryStatus.watching => AppIcons.watching,
    EntryStatus.planned => AppIcons.planned,
    EntryStatus.completed => AppIcons.check,
    EntryStatus.onHold => AppIcons.onHold,
    EntryStatus.dropped => AppIcons.dropped,
    EntryStatus.rewatching => AppIcons.rewatching,
  };

  @override
  Widget build(BuildContext context) {
    return AppIcon(
      iconFor(status),
      size: size,
      color: status != EntryStatus.completed
          ? color
          : green
          ? Tokens.live
          : Tokens.inkMuted,
    );
  }
}
