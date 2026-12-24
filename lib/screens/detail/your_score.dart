import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/score_key.dart';
import '../../app/shown_entries.dart';
import '../../detail/title_entry.dart';

/// The user's own score at the end of the Detail action row, as shown: a
/// score not saved yet included.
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
    return ScoreKey(
      entryId: entry.entryId,
      score: shown == null ? entry.score : shown.score,
    );
  }
}
