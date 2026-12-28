import 'package:flutter/widgets.dart';

import '../../components/cap_centered_text.dart';
import '../../components/close_only_guard.dart';
import '../../components/episode_control.dart';
import '../../components/flat_key.dart';
import '../../components/phone_window.dart';
import '../../components/pressable.dart';
import '../../components/step_plate.dart';
import '../../components/touch_target.dart';
import '../../components/typed_count.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icon.dart';
import '../../icons/app_icons.dart';
import '../../icons/icon_def.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import 'phone_panel_score.dart';
import 'phone_status_keys.dart';

/// What the episode control does: takes a number typed, and steps down (null
/// at none) and up, told how many.
typedef EpisodeSteps = ({
  ValueChanged<int> onSet,
  ValueChanged<int>? onMinus,
  ValueChanged<int> onPlus,
});

/// What a phone's quick panel holds under its top, everything in sight in the
/// order it is used: the episode, the six statuses, your score, then Open
/// details beside the key that removes the title. On its side they stand in
/// two columns, the statuses in the second.
class PhonePanelEdits extends StatelessWidget {
  const PhonePanelEdits({
    super.key,
    required this.row,
    required this.listed,
    required this.onStatus,
    required this.steps,
    required this.onOpen,
    required this.onRemove,
    required this.onWrongTitle,
  });

  final LibraryRow row;

  /// Off for a title not on the list: only a status can be picked.
  final bool listed;
  final ValueChanged<EntryStatus> onStatus;
  final EpisodeSteps steps;
  final VoidCallback? onOpen;
  final VoidCallback onRemove;
  final VoidCallback? onWrongTitle;

  // the words beside the plus, left off where the count needs their room
  static String? _fitPlusWords(
    String words,
    CardCount count,
    double width,
    TextScaler textScaler,
  ) =>
      Tokens.touchTarget +
              TypedCount.widthFor(count, textScaler) +
              StepPlate.plusWidthFor(words, textScaler) +
              // the lines between the three
              2 <=
          width
      ? words
      : null;

  Widget _episode() => LayoutBuilder(
    builder: (context, room) {
      final count = countLibraryRow(row);
      final more = listed && count.done != count.total;
      return EpisodeControl(
        wide: true,
        count: count,
        progress: getWatchedShare(row),
        onSet: listed ? steps.onSet : null,
        onMinus: listed ? steps.onMinus : null,
        onPlus: more ? steps.onPlus : null,
        plusWords: more
            ? _fitPlusWords(
                'Episode ${row.episodesWatched + 1}',
                count,
                room.maxWidth,
                MediaQuery.textScalerOf(context),
              )
            : null,
      );
    },
  );

  Widget _foot() {
    final keys = [
      if (onOpen case final open?) ('Open details', open),
      if (onWrongTitle case final wrong?) ('Wrong title', wrong),
    ];
    return CloseOnlyGuard(
      child: Row(
        children: [
          for (final (label, run) in keys) ...[
            Expanded(child: _FootKey(label, onPressed: run)),
            const SizedBox(width: Tokens.space2),
          ],
          if (keys.isEmpty) const Spacer(),
          SizedBox(
            width: Tokens.touchTarget,
            child: _FootKey(
              'Remove from list',
              icon: AppIcons.bin,
              onPressed: listed ? onRemove : null,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final statuses = PhoneStatusKeys(
      current: listed ? row.status : null,
      onStatus: onStatus,
    );
    final score = PhonePanelScore(
      entryId: row.entryId,
      score: listed ? row.score : null,
      enabled: listed,
    );
    // room for the Nekomimi over the status
    const peek = SizedBox(height: Tokens.peekRoom);
    if (!isPhoneOnSide(context)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _episode(),
          peek,
          statuses,
          const SizedBox(height: Tokens.space2),
          score,
          const SizedBox(height: Tokens.space2),
          _foot(),
        ],
      );
    }
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_episode(), score, _foot()],
          ),
        ),
        const SizedBox(width: Tokens.space4),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: Tokens.peekRoom),
            child: statuses,
          ),
        ),
      ],
    );
  }
}

/// A key as wide as its room; with an [icon] in place of its word it is red.
class _FootKey extends StatelessWidget {
  const _FootKey(this.label, {this.icon, required this.onPressed});

  final String label;
  final IconDef? icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final icon = this.icon;
    final ink = onPressed == null
        ? Tokens.inkMuted
        : icon == null
        ? Tokens.ink
        : Tokens.red;
    return Pressable(
      label: label,
      onPressed: onPressed,
      builder: (context, state) => FlatKey(
        words: icon == null,
        face: true,
        tint: icon == null || onPressed == null ? Tokens.ink : Tokens.red,
        lit: state.hovered || state.focused,
        sunk: state.pressed,
        child: Container(
          width: double.infinity,
          height: TouchTarget.keyHeight,
          padding: const EdgeInsets.symmetric(horizontal: Tokens.space2),
          alignment: Alignment.center,
          child: icon == null
              ? ExcludeSemantics(
                  child: CapCenteredText(label, style: AppText.label(ink)),
                )
              : AppIcon(icon, size: Tokens.iconSize, color: ink),
        ),
      ),
    );
  }
}
