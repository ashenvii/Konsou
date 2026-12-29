import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/episode_control.dart';
import '../../components/icon_square_button.dart';
import '../../components/status_icon.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import '../../library/entry_status.dart';
import '../../library/row_labels.dart';
import 'detail_frame.dart';
import 'detail_shape.dart';

/// The user's own controls for a title, under its name on the Detail page,
/// as one row of keys: the status as the one main key (it opens the status
/// menu), the episode count with minus and plus, [score], then [more]. Off
/// the list: Add to list alone, opening the same menu. [statusOnly] keeps
/// just the status key, for the jump bar, its icon alone where the page is as
/// narrow as a phone. On a phone ⋯ is at the page's top
/// instead, and upright the status key stands alone and centred over the rest.
class EntryControls extends StatelessWidget {
  const EntryControls({
    super.key,
    required this.statusEntries,
    this.status,
    this.watched = 0,
    this.turns = 0,
    this.total,
    this.onMinus,
    this.onPlus,
    this.onSetEpisodes,
    this.more,
    this.score,
    this.statusOnly = false,
  });

  /// The status menu: the Library's, with its locks.
  final List<MenuEntry> statusEntries;

  /// Null when the title is not on the list.
  final EntryStatus? status;
  final int watched;

  /// Goes up when something else than a press here changed [watched].
  final int turns;

  /// Null when MAL does not know the total.
  final int? total;

  /// Minus and plus, told how many episodes each step takes when held.
  final ValueChanged<int>? onMinus;
  final ValueChanged<int>? onPlus;

  /// The count typed into the display.
  final ValueChanged<int>? onSetEpisodes;

  /// ⋯ and its menu, for a title on the list.
  final Widget? more;

  /// The user's score, a key that opens the ten stars.
  final Widget? score;
  final bool statusOnly;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final shape = DetailFrame.shapeOf(context);
    final phone = !statusOnly && shape == DetailShape.phone;
    final more = shape != DetailShape.wide || statusOnly ? null : this.more;
    final key = _menuKey(
      label: status?.label ?? 'Add to list',
      icon: status == null ? null : getStatusIcon(status),
      // beside the title there is no room for a word
      iconOnly: statusOnly && shape == DetailShape.phone,
    );
    if (status == null || statusOnly) {
      return Align(
        alignment: phone ? Alignment.center : Alignment.centerLeft,
        widthFactor: 1,
        child: key,
      );
    }
    final keys = Wrap(
      alignment: phone ? WrapAlignment.center : WrapAlignment.start,
      spacing: Tokens.space2,
      runSpacing: Tokens.space2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        if (!phone) key,
        EpisodeControl(
          count: countCard(onList: true, watched: watched, total: total),
          progress: shareWatched(watched, total),
          turns: turns,
          onSet: onSetEpisodes,
          onMinus: onMinus,
          onPlus: onPlus,
        ),
        ?score,
        ?more,
      ],
    );
    return phone
        ? Center(
            widthFactor: 1,
            heightFactor: 1,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                key,
                const SizedBox(height: Tokens.space2),
                keys,
              ],
            ),
          )
        : keys;
  }

  // the main key: the status with its mark, or Add to list, opening the menu
  Widget _menuKey({
    required String label,
    required IconDef? icon,
    required bool iconOnly,
  }) => AppPopover(
    gap: Tokens.space1,
    builder: (context, handle) => iconOnly
        ? IconSquareButton(
            icon: icon ?? AppIcons.plus,
            label: label,
            main: true,
            onPressed: handle.open,
          )
        : AppButton(
            label: label,
            icon: icon,
            opensMenu: true,
            menuOpen: handle.isOpen,
            onPressed: handle.open,
          ),
    popoverBuilder: (context, handle) => AppMenu(
      entries: [for (final entry in statusEntries) entry.thenRun(handle.close)],
    ),
  );
}
