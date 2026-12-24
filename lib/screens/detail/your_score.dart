import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/rate_panel.dart';
import '../../app/shown_entries.dart';
import '../../components/app_popover.dart';
import '../../components/labelled_key.dart';
import '../../components/menu_chevron.dart';
import '../../components/pressable.dart';
import '../../components/score_tip.dart';
import '../../design/tokens.dart';
import '../../detail/title_entry.dart';
import '../../icons/score_star.dart';

/// The user's own score at the end of the Detail action row: a flat key with
/// the star in pop and the number, or Rate with a grey star. A click opens
/// the ten stars to set or clear it.
class YourScore extends ConsumerWidget {
  const YourScore({super.key, required this.entry});

  final TitleEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // as shown, a score not saved yet included; the page's own copy until the
    // shown entries are read
    final shown = ref.watch(
      shownEntryProvider.select(
        (map) => map.value?.findEntry(
          entry.entryId,
          own: (
            entryId: entry.entryId,
            status: entry.status,
            episodes: entry.episodesWatched,
            score: entry.score,
          ),
        ),
      ),
    );
    final score = shown == null ? entry.score : shown.score;
    return AppPopover(
      gap: Tokens.space1,
      builder: (context, handle) => Pressable(
        label: 'Your score',
        onPressed: handle.open,
        expanded: handle.isOpen,
        builder: (context, state) => LabelledKey(
          mark: ScoreTip(
            yours: true,
            child: ScoreStar(
              size: Tokens.iconSize,
              color: handle.isOpen
                  ? Tokens.onPop
                  : (score == null ? Tokens.inkMuted : Tokens.pop),
            ),
          ),
          label: score?.toString() ?? 'Rate',
          lit: state.hovered || state.focused,
          sunk: state.pressed,
          on: handle.isOpen,
          // the arrow the Library's menu keys have, turning as it opens
          trailing: MenuChevron(
            color: handle.isOpen ? Tokens.onPop : Tokens.inkMuted,
            open: handle.isOpen,
            gap: 0,
          ),
        ),
      ),
      popoverBuilder: (context, handle) => RatePanel(
        entryId: entry.entryId,
        score: score,
        onPicked: handle.close,
      ),
    );
  }
}
