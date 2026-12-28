import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';

/// A Library row of one entry, [entryId], for tests that need rows without a
/// database. The fields are [LibraryEntry]'s; [name] falls back to the id and
/// [changedAt] to [addedAt].
LibraryRow buildRow(
  String entryId, {
  String? name,
  EntryStatus status = EntryStatus.watching,
  int episodesWatched = 0,
  int addedAt = 0,
  int? changedAt,
  int? score,
  double? malScore,
  int? malId,
  bool hasDetails = false,
  bool scorePending = false,
  int? episodes,
  String? mediaType,
  String? startDate,
  String? broadcastTime,
  bool isNotAired = false,
  String? airingStatus,
  String? season,
  List<String> genres = const [],
  List<String> studios = const [],
  bool hasNotes = false,
  int? airedEpisodes,
  List<String>? entryIds,
  int? seasonsDone,
  int? seasonsTotal,
  int? seasonNumber,
}) => LibraryRow(
  current: LibraryEntry(
    entryId: entryId,
    name: name ?? entryId,
    status: status,
    episodesWatched: episodesWatched,
    addedAt: addedAt,
    changedAt: changedAt ?? addedAt,
    score: score,
    malScore: malScore,
    malId: malId,
    hasDetails: hasDetails,
    scorePending: scorePending,
    episodes: episodes,
    mediaType: mediaType,
    startDate: startDate,
    broadcastTime: broadcastTime,
    isNotAired: isNotAired,
    airingStatus: airingStatus,
    season: season,
    genres: genres,
    studios: studios,
    hasNotes: hasNotes,
    airedEpisodes: airedEpisodes,
  ),
  entryIds: entryIds ?? [entryId],
  addedAt: addedAt,
  changedAt: changedAt ?? addedAt,
  seasonsDone: seasonsDone,
  seasonsTotal: seasonsTotal,
  seasonNumber: seasonNumber,
);

const _genres = [
  'Action', 'Adventure', 'Avant Garde', 'Award Winning', 'Boys Love', //
  'Comedy', 'Drama', 'Fantasy', 'Girls Love', 'Gourmet', 'Horror', 'Mystery',
  'Adult Cast', 'Combat Sports', 'High Stakes Game', 'Romantic Subtext',
  'Idols (Female)', 'Performing Arts', 'Strategy Game', 'Slice of Life',
];

/// [count] titles with varied genres, long studio names, years, lengths and
/// scores, as a full library has.
List<LibraryRow> manyRows(int count) => [
  for (var i = 0; i < count; i++)
    buildRow(
      'many$i',
      name: 'Title $i of a full library',
      status: EntryStatus.values[i % EntryStatus.values.length],
      episodesWatched: i % 24,
      addedAt: i,
      malId: i + 1,
      hasDetails: true,
      score: i % 3 == 0 ? null : 1 + i % 10,
      malScore: 5 + (i % 45) / 10,
      episodes: 1 + i % 150,
      mediaType: ['tv', 'movie', 'ova', 'ona', 'tv_special', 'music'][i % 6],
      startDate: '${1963 + i % 64}-04-01',
      airingStatus: 'finished_airing',
      season: ['winter', 'spring', 'summer', 'fall'][i % 4],
      genres: [for (var g = 0; g < 4; g++) _genres[(i * 7 + g * 3) % 20]],
      studios: ['Studio number ${i % 60} with a long working name'],
    ),
];
