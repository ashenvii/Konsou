import 'package:flutter/widgets.dart';

import '../../components/app_button.dart';
import '../../components/app_menu.dart';
import '../../components/app_popover.dart';
import '../../components/cap_centered_text.dart';
import '../../components/count_display.dart';
import '../../components/episode_steppers.dart';
import '../../components/status_mark.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/icon_def.dart';
import '../../library/entry_status.dart';
import '../../library/row_labels.dart';
import 'detail_frame.dart';

/// The user's own controls for a title, one row under its name on the
/// Detail page, in the quick panel's order: the status as the one main key
/// (it opens the status menu), [more], the episode count with minus and
/// plus, and [score]. Off the list: Add to list alone, opening the same
/// menu. [statusOnly] keeps just the status key, for the jump bar. On a
/// phone width the status key stands alone and centred, the count and score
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
  final VoidCallback? onMinus;
  final VoidCallback? onPlus;

  /// ⋯ and its menu, for a title on the list.
  final Widget? more;

  /// The user's score, a key that opens the ten stars.
  final Widget? score;
  final bool statusOnly;

  @override
  Widget build(BuildContext context) {
    final status = this.status;
    final key = _menuKey(
      label: status?.label ?? 'Add to list',
      icon: status == null ? null : StatusMark.iconFor(status),
    );
    final phone = !statusOnly && DetailFrame.isPhone(context);
    if (status == null || statusOnly) {
      return Align(
        alignment: phone ? Alignment.center : Alignment.centerLeft,
        widthFactor: 1,
        child: key,
      );
    }
    final more = this.more;
    final score = this.score;
    final word = CapCenteredText('Episode', style: AppText.label(Tokens.ink));
    final counter = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        CountDisplay.of(
          countCard(onList: true, watched: watched, total: total),
          progress: shareWatched(watched, total),
        ),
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
          const SizedBox(height: Tokens.space2),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: Tokens.space2,
            runSpacing: Tokens.space2,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [phoneCount, ?score],
          ),
        ],
      );
    }
    return Wrap(
      spacing: Tokens.space2,
      runSpacing: Tokens.space2,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        key,
        ?more,
        // the count stands a step apart from the keys before it
        Padding(
          padding: const EdgeInsets.only(left: Tokens.space2),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              word,
              const SizedBox(width: Tokens.space3),
              counter,
            ],
          ),
        ),
        ?score,
      ],
    );
  }

  // the main key: the status with its mark, or Add to list, opening the menu
  Widget _menuKey({required String label, required IconDef? icon}) =>
      AppPopover(
        gap: Tokens.space1,
        builder: (context, handle) => AppButton(
          label: label,
          icon: icon,
          opensMenu: true,
          menuOpen: handle.isOpen,
          onPressed: handle.open,
        ),
        popoverBuilder: (context, handle) => AppMenu(
          entries: [
            for (final entry in statusEntries) entry.thenRun(handle.close),
          ],
        ),
      );
}
