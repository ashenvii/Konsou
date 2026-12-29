import '../../app/toast_words.dart';
import '../../library/count_format.dart';
import '../../library/entry_status.dart';
import '../../library/library_row.dart';
import '../../library/row_labels.dart';
import '../../library/watching_titles.dart';
import '../../library/when_format.dart';

/// The next episode of a title: one more than what is watched when there is
/// one to watch, else the first that is not out.
int getNextEpisode(WatchingTitle title) =>
    title.place == WatchingPlace.ready || title.aired == null
    ? title.row.episodesWatched + 1
    : title.aired! + 1;

/// What a screen reader says for the key that adds [episode].
String describeNextEpisode(int episode) => 'Watched episode $episode';

/// The small line of a title with something to watch: its count, and whether
/// the next episode is the last.
String formatWatched(WatchingTitle title) {
  final row = title.row;
  final count = countLibraryRow(row);
  return joinParts([
    '${count.done} / ${count.total}',
    if (title.place == WatchingPlace.ready &&
        row.episodesWatched + 1 == row.episodes)
      'Last episode',
  ]);
}

/// The small line of a title just completed, after its status: your score.
String formatFinished(LibraryRow row) =>
    row.score == null ? '' : formatYourScore(row.score!);

/// The small line of a title that waits: "Episode 9 · 23:30".
String formatNextEpisode(WatchingTitle title) => joinParts([
  'Episode ${getNextEpisode(title)}',
  if (title.nextAt case final next?) formatClock(next.toLocal()),
]);

/// What stands at the end of a title with no time for its next episode: the
/// day it begins when MAL says one.
String formatNoTime(LibraryRow row) =>
    (row.isNotAired ? formatMalDate(row.startDate) : null) ?? 'No date yet';

/// What a screen reader says for [title], shown as [name].
String describeWatching(WatchingTitle title, String name, DateTime now) {
  final row = title.row;
  final count = countLibraryRow(row);
  return joinSpoken([
    formatTitle(name),
    if (row.status != EntryStatus.watching) row.status.label,
    if ((row.episodes ?? 0) > 0)
      '${count.done} of ${formatCountOf(row.episodes!, 'episode')}'
    else
      '${count.done} watched',
    ?formatBehind(row, aired: title.aired),
    ...switch (title.place) {
      WatchingPlace.coming => [
        'episode ${getNextEpisode(title)}',
        '${formatComingDay(title.nextAt!, now)} at '
            '${formatClock(title.nextAt!.toLocal())}',
        'in ${describeCountdown(title.nextAt!.difference(now))}',
      ],
      WatchingPlace.undated => [formatNoTime(row)],
      WatchingPlace.seen => ['all watched'],
      WatchingPlace.ready => const <String>[],
    },
  ]);
}
