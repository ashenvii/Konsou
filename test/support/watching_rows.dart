import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';

import 'library_rows.dart';

/// The MAL id of the first of [buildWatchingRows]; the rest count up.
const firstWatchingId = 7001;

/// A tv series of [episodes] on the air whose newest episode, the [aired]th,
/// came out [ago] before the clock, so the next is a week after that.
LibraryRow buildAiringRow(
  String id, {
  required int malId,
  String? name,
  required int aired,
  required int watched,
  required Duration ago,
  int? episodes = 24,
  EntryStatus status = EntryStatus.watching,
}) {
  final first = DateTime.now()
      .toUtc()
      .subtract(ago + Duration(days: 7 * (aired - 1)))
      // MAL gives the day and time in Japan
      .add(const Duration(hours: 9));
  String two(int part) => '$part'.padLeft(2, '0');
  return buildRow(
    id,
    name: name,
    malId: malId,
    hasDetails: true,
    status: status,
    episodes: episodes,
    episodesWatched: watched,
    airingStatus: 'currently_airing',
    mediaType: 'tv',
    airedEpisodes: aired,
    startDate: '${first.year}-${two(first.month)}-${two(first.day)}',
    broadcastTime: '${two(first.hour)}:${two(first.minute)}',
  );
}

/// A Watching list with every kind of title in it: new episodes, seasons that
/// are over, a rewatch, what comes today, tomorrow and later, one with no
/// date and one that is all watched.
List<LibraryRow> buildWatchingRows() {
  var id = firstWatchingId;
  LibraryRow over(
    String name, {
    required int watched,
    required int episodes,
    int changedAt = 0,
    EntryStatus status = EntryStatus.watching,
  }) => buildRow(
    name,
    malId: id++,
    hasDetails: true,
    status: status,
    episodes: episodes,
    episodesWatched: watched,
    airingStatus: 'finished_airing',
    mediaType: 'tv',
    changedAt: changedAt,
  );
  return [
    buildAiringRow(
      'The Apothecary Diaries',
      malId: id++,
      aired: 7,
      watched: 5,
      ago: const Duration(hours: 5),
    ),
    buildAiringRow(
      'Spy x Family',
      malId: id++,
      aired: 9,
      watched: 8,
      ago: const Duration(days: 2),
      episodes: 13,
    ),
    over('Vinland Saga', watched: 14, episodes: 24, changedAt: 9),
    over(
      'That Time I Got Reincarnated as a Slime: The Movie Edition, Second '
      'Season Part Two',
      watched: 11,
      episodes: 12,
      changedAt: 8,
    ),
    over(
      'Mushishi',
      watched: 3,
      episodes: 26,
      changedAt: 7,
      status: EntryStatus.rewatching,
    ),
    over('Hunter x Hunter', watched: 112, episodes: 148, changedAt: 6),
    buildAiringRow(
      'Dandadan',
      malId: id++,
      aired: 8,
      watched: 8,
      ago: const Duration(days: 6, hours: 23, minutes: 20),
      episodes: 12,
    ),
    buildAiringRow(
      'Frieren: Beyond Journey\'s End',
      malId: id++,
      aired: 10,
      watched: 10,
      ago: const Duration(days: 5, hours: 22),
      episodes: 28,
    ),
    buildAiringRow(
      'Blue Lock',
      malId: id++,
      aired: 4,
      watched: 4,
      ago: const Duration(days: 3),
    ),
    buildRow(
      'Chainsaw Man',
      malId: id++,
      hasDetails: true,
      episodes: 12,
      isNotAired: true,
      airingStatus: 'not_yet_aired',
      mediaType: 'tv',
      startDate: '2099',
    ),
    over('Odd Taxi', watched: 13, episodes: 13),
  ];
}
