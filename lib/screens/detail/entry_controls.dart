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

/// The user's own controls for a title, under its name on the Detail page,
/// as one widget: a single plate holding every key at the control height,
/// the status as the one main key (it opens the status menu) with [more]
/// beside it, then the episode count with minus and plus, then [score], the
/// groups spaced apart. Off the list: Add to list alone, opening the same
/// menu. [statusOnly] keeps just the status key, for the jump bar. On a
/// phone width the plate is centred and wraps, and ⋯ is in the page's top
/// bar instead.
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
    // one plate behind every key, so the bar reads as one widget
    final bar = DecoratedBox(
      decoration: const BoxDecoration(
        color: Tokens.actionPlate,
        borderRadius: Tokens.keyCorners,
      ),
      child: Padding(
        padding: const EdgeInsets.all(Tokens.space1),
        child: Wrap(
          alignment: phone ? WrapAlignment.center : WrapAlignment.start,
          spacing: Tokens.space2,
          runSpacing: Tokens.space2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                key,
                if (more != null) ...[
                  const SizedBox(width: Tokens.space1),
                  more,
                ],
              ],
            ),
            // the word goes over the count when the row has no room for
            // both, on a phone or with large text
            Wrap(
              alignment: phone ? WrapAlignment.center : WrapAlignment.start,
              spacing: Tokens.space3,
              runSpacing: Tokens.space2,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: Tokens.space2),
                  child: word,
                ),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _count(),
                    const SizedBox(width: Tokens.space1),
                    EpisodeSteppers(
                      onMinus: onMinus,
                      onPlus: onPlus,
                      flat: true,
                    ),
                  ],
                ),
              ],
            ),
            ?score,
          ],
        ),
      ),
    );
    return phone
        ? Align(alignment: Alignment.center, widthFactor: 1, child: bar)
        : bar;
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
