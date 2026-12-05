import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered_text.dart';
import '../../components/count_display.dart';
import '../../components/episode_steppers.dart';
import '../../components/status_mark.dart';
import '../../components/typed_count.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/icon_def.dart';
import '../../library/entry_status.dart';
import '../../library/row_labels.dart';
import 'detail_frame.dart';

/// The user's own controls for a title, one row under its name on the
/// Detail page, in the quick panel's order and in three groups: the status
/// as the one main key (it opens the status menu) joined to [more] as one
/// split key, then the episode count with minus and plus on a plate, then
/// [score] on a plate. Off the list: Add to list alone, opening the same
/// menu. [statusOnly] keeps just the status key, for the jump bar. On a
/// phone width the status key stands alone and centred, the two plates
/// centred under it, and ⋯ is in the page's top bar instead.
class EntryControls extends StatelessWidget {
  const EntryControls({
    super.key,
    required this.statusEntries,
    this.status,
    this.watched = 0,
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

  // the count, typed into when the controls can set it
  Widget _count() {
    final count = countCard(onList: true, watched: watched, total: total);
    final progress = shareWatched(watched, total);
    final set = onSetEpisodes;
    return set == null
        ? CountDisplay.of(count, progress: progress)
        : TypedCount(count: count, progress: progress, onSet: set);
  }

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final phone = !statusOnly && DetailFrame.isPhone(context);
    final more = phone || statusOnly ? null : this.more;
    final key = _menuKey(
      label: status?.label ?? 'Add to list',
      icon: status == null ? null : StatusMark.iconFor(status),
      corners: more == null ? Tokens.keyCorners : Tokens.keyCornersStart,
    );
    if (status == null || statusOnly) {
      return Align(
        alignment: phone ? Alignment.center : Alignment.centerLeft,
        widthFactor: 1,
        child: key,
      );
    }
    final score = this.score;
    final word = CapCenteredText('Episode', style: AppText.label(Tokens.ink));
    final counter = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _count(),
        const SizedBox(width: Tokens.space1),
        EpisodeSteppers(onMinus: onMinus, onPlus: onPlus, flat: true),
      ],
    );
    if (phone) {
      // the word goes over the count when the row has no room for both, as
      // with large text
      final phoneCount = Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Tokens.space3,
        runSpacing: Tokens.space2,
        children: [word, counter],
      );
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          key,
          const SizedBox(height: Tokens.space3),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Tokens.space3,
            runSpacing: Tokens.space2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              _Plate(child: phoneCount),
              if (score != null) _Plate(child: score),
            ],
          ),
        ],
      );
    }
    return Wrap(
      spacing: Tokens.space3,
      runSpacing: Tokens.space2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        // status and ⋯ one split key, the seam a pixel of the ground
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            key,
            if (more != null) ...[const SizedBox(width: 1), more],
          ],
        ),
        _Plate(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(width: Tokens.space2),
              word,
              const SizedBox(width: Tokens.space3),
              counter,
            ],
          ),
        ),
        if (score != null) _Plate(child: score),
      ],
    );
  }

  // the main key: the status with its mark, or Add to list, opening the menu
  Widget _menuKey({
    required String label,
    required IconDef? icon,
    required BorderRadius corners,
  }) => AppPopover(
    gap: Tokens.space1,
    builder: (context, handle) => AppButton(
      label: label,
      icon: icon,
      corners: corners,
      opensMenu: true,
      menuOpen: handle.isOpen,
      onPressed: handle.open,
    ),
    popoverBuilder: (context, handle) => AppMenu(
      entries: [for (final entry in statusEntries) entry.thenRun(handle.close)],
    ),
  );
}

/// One group of the action row on a dark plate, so its keys read as one.
class _Plate extends StatelessWidget {
  const _Plate({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: const BoxDecoration(
      color: Tokens.actionPlate,
      borderRadius: Tokens.keyCorners,
    ),
    child: Padding(padding: const EdgeInsets.all(Tokens.space1), child: child),
  );
}
