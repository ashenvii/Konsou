import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/toast_host.dart';
import '../../components/ago_refresh.dart';
import '../../design/text_styles.dart';
import '../../design/tokens.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import '../../library/watching_titles.dart';
import '../../library/when_format.dart';
import 'panel_notice_words.dart';

/// Where you are in [row] at [now], in two parts, either null when there is
/// nothing to say: how far behind you are or that all of it is watched, and
/// when the next episode comes or how many are left. A title not [listed] yet
/// says how to add it.
({String? lead, String? next}) describeWhereYouAre(
  LibraryRow row,
  DateTime now, {
  bool listed = true,
}) {
  if (!listed) return (lead: null, next: 'Pick a status to add it');
  if (row.isNotLinked) return (lead: null, next: null);
  final title = placeWatching(row, now);
  if (row.status == EntryStatus.completed ||
      title.place == WatchingPlace.seen) {
    return (lead: 'All watched', next: null);
  }
  final left = (row.episodes ?? 0) - row.episodesWatched;
  return (
    lead: formatBehind(row, aired: title.aired),
    next: switch (title.nextAt) {
      _ when row.isNotAired => switch (formatMalDate(row.startDate)) {
        final date? => 'Starts $date',
        null => 'No date yet',
      },
      final next? =>
        'Episode ${title.aired! + 1} in '
            '${formatCountdown(next.difference(now))}',
      null when !title.isOnAir && left > 0 => '$left to go',
      null => null,
    },
  );
}

/// The line at the top of a phone's quick panel that says where you are
/// ([describeWhereYouAre]). It makes way for why an edit did not go through,
/// and nothing in the panel moves.
class WhereYouAre extends ConsumerStatefulWidget {
  const WhereYouAre({super.key, required this.row, required this.listed});

  final LibraryRow row;
  final bool listed;

  @override
  ConsumerState<WhereYouAre> createState() => _WhereYouAreState();
}

class _WhereYouAreState extends ConsumerState<WhereYouAre> with AgoRefresh {
  @override
  Widget build(BuildContext context) {
    final (:lead, :next) = describeWhereYouAre(
      widget.row,
      DateTime.now(),
      listed: widget.listed,
    );
    final notice = ref.watch(panelNoticeProvider);
    final style = AppText.label(
      Tokens.inkSoft,
      size: Tokens.touchChipText,
    ).wrapped;
    return Stack(
      children: [
        Visibility(
          visible: notice == null,
          maintainSize: true,
          maintainAnimation: true,
          maintainState: true,
          child: Text.rich(
            TextSpan(
              children: [
                if (lead != null)
                  TextSpan(
                    text: lead,
                    style: TextStyle(color: Tokens.live),
                  ),
                if (lead != null && next != null)
                  const TextSpan(text: partsDot),
                // a line of its own height with nothing to say
                TextSpan(text: next ?? (lead == null ? ' ' : '')),
              ],
            ),
            style: style,
          ),
        ),
        if (notice != null)
          Positioned.fill(
            child: PanelNoticeWords(
              notice.text,
              failed: notice.failed,
              size: Tokens.touchChipText,
            ),
          ),
      ],
    );
  }
}
