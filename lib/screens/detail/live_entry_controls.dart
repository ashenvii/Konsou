import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/entry_actions.dart';
import '../../app/library_providers.dart';
import '../../app/shown_entries.dart';
import '../../components/status_menu_entries.dart';
import '../../detail/title_details.dart';
import '../../detail/title_entry.dart';
import '../../library/earlier_titles.dart';
import 'entry_controls.dart';
import 'entry_more_key.dart';

/// The entry controls wired to the list: they edit [entry], or add the title
/// of [details] when there is no entry.
class LiveEntryControls extends ConsumerWidget {
  const LiveEntryControls({
    super.key,
    this.entry,
    this.details,
    this.statusOnly = false,
    this.score,
    this.onUnlinked,
  }) : assert(entry != null || details != null);

  final TitleEntry? entry;
  final TitleDetails? details;
  final bool statusOnly;

  /// The user's score key, at the end of the row.
  final Widget? score;

  /// "Wrong title" took the entry off this page: show its page picker.
  final VoidCallback? onUnlinked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // read when used: the controls draw before any edit is asked for
    EntryActions actions() => ref.read(entryActionsProvider);
    final entry = this.entry;
    final details = this.details;
    if (entry == null) {
      return EntryControls(
        statusOnly: statusOnly,
        statusEntries: buildStatusMenuEntries(
          onPick: (status) => actions().add(
            EarlierTitle(
              malId: details!.malId,
              name: details.name,
              isExtra: false,
              mediaType: details.mediaType,
              startDate: details.startDate,
              episodes: details.episodes,
            ),
            status,
            airing: details.airingStatus,
          ),
        ),
      );
    }
    final id = entry.entryId;
    // as shown, an edit not saved yet included; the page's own copy until
    // the shown entries are read
    final shown = ref.watch(
      shownEntryProvider.select(
        (map) => map.value?.findEntry(
          id,
          own: (
            entryId: id,
            status: entry.status,
            episodes: entry.episodesWatched,
            score: entry.score,
          ),
        ),
      ),
    );
    final status = shown?.status ?? entry.status;
    final watched = shown?.episodes ?? entry.episodesWatched;
    final onUnlinked = this.onUnlinked;
    return EntryControls(
      statusOnly: statusOnly,
      more: onUnlinked == null
          ? null
          : EntryMoreKey(entry: entry, onUnlinked: onUnlinked),
      score: score,
      status: status,
      watched: watched,
      turns: ref.watch(
        shownEntryProvider.select((map) => map.value?.countTurns(id) ?? 0),
      ),
      total: details?.episodes,
      statusEntries: buildStatusMenuEntries(
        current: status,
        onPick: (status) => actions().setStatus(id, status),
      ),
      onMinus: watched > 0 ? (by) => actions().stepEpisodes(id, -by) : null,
      onPlus: (by) => actions().stepEpisodes(id, by),
      onSetEpisodes: (count) => actions().setEpisodes(id, count),
    );
  }
}
