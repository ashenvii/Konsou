import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/library_providers.dart';
import '../../components/app_button.dart';
import '../../components/icon_square_button.dart';
import '../../components/status_chip.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../icons/app_icons.dart';
import '../../library/entry_status.dart';
import '../../library/watching_titles.dart';
import '../../library/when_format.dart';
import 'watching_words.dart';

/// What stands at the end of a title on Watching: the plus for its next
/// episode, the time left until it comes, or the key that completes it. One
/// that has left Watching since the page opened has its status.
class WatchingEnd extends ConsumerWidget {
  const WatchingEnd({
    super.key,
    required this.title,
    required this.now,
    required this.onPanel,
  });

  final WatchingTitle title;
  final DateTime now;

  /// Opens the title's quick panel.
  final VoidCallback onPanel;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final row = title.row;
    if (!row.status.isWatching) {
      return StatusChip(status: row.status, onPressed: onPanel);
    }
    return switch (title.place) {
      WatchingPlace.ready => AppButton(
        label: '${getNextEpisode(title)}',
        spoken: describeNextEpisode(getNextEpisode(title)),
        digits: true,
        icon: AppIcons.plus,
        kind: ButtonKind.secondary,
        onPressed: () => ref.read(entryActionsProvider).addEpisode(row.entryId),
      ),
      WatchingPlace.coming => _words(
        formatCountdown(title.nextAt!.difference(now)),
        AppText.tally(Tokens.live),
      ),
      // MAL does not let one on the air be completed
      WatchingPlace.seen when !title.isOnAir => IconSquareButton(
        icon: AppIcons.check,
        label: 'Mark as Completed',
        onPressed: () => ref
            .read(entryActionsProvider)
            .setStatus(row.entryId, EntryStatus.completed),
      ),
      WatchingPlace.undated || WatchingPlace.seen => _words(
        formatNoTime(row),
        AppText.caption(Tokens.inkMuted),
      ),
    };
  }

  // the title's own label says it to a screen reader
  static Widget _words(String text, TextStyle style) => ExcludeSemantics(
    child: Text(text, maxLines: 1, softWrap: false, style: style),
  );
}
