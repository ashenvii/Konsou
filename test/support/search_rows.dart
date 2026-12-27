import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/title_language.dart';

/// A row for a title on the list.
QuickRow buildListedRow(
  String id,
  String name,
  EntryStatus status, {
  int watched = 0,
  int? episodes,
  int? score,
  int malId = 0,
  String mediaType = 'tv',
}) => buildQuickRowFromEntry(
  LibraryEntry(
    entryId: id,
    name: name,
    status: status,
    episodesWatched: watched,
    episodes: episodes,
    score: score,
    addedAt: 0,
    changedAt: 0,
    malId: malId,
    mediaType: mediaType,
    startDate: '2021-01-12',
    malScore: 8.31,
  ),
);

/// A row for a title MAL found that is not on the list.
QuickRow buildFoundRow(
  int malId,
  String name, {
  String type = 'tv',
  List<String> genres = const [],
  int members = 1000,
  double? score = 7.4,
  int batch = 0,
  String? under,
}) => buildQuickRowFromPage(
  {
    'id': malId,
    'title': name,
    'media_type': type,
    'mean': score,
    'start_date': type == 'movie' ? '2019-02-15' : '2022-04-01',
    'num_list_users': members,
    'genres': [
      for (final genre in genres) {'name': genre},
    ],
  },
  TitleLanguage.romaji,
  batch: batch,
  under: under,
);

/// What a search for "to" finds, long names among them.
final searchRows = [
  buildListedRow(
    'a',
    'That Time I Got Reincarnated as a Slime Season 2 Part 2',
    EntryStatus.watching,
    watched: 7,
    episodes: 12,
    score: 8,
    malId: 1,
  ),
  buildListedRow(
    'b',
    'Tokyo Godfathers',
    EntryStatus.completed,
    watched: 1,
    episodes: 1,
    score: 10,
    malId: 2,
    mediaType: 'movie',
  ),
  buildListedRow(
    'c',
    'Tower of God',
    EntryStatus.rewatching,
    watched: 1071,
    malId: 3,
  ),
  buildListedRow('d', 'Toradora!', EntryStatus.planned, malId: 4),
  buildFoundRow(
    5,
    'Is It Wrong to Try to Pick Up Girls in a Dungeon? Arrow of the Orion',
    type: 'movie',
  ),
  buildFoundRow(6, 'To Your Eternity', genres: ['Drama']),
  buildFoundRow(7, 'Tokyo Ghoul', genres: ['Action', 'Horror'], members: 9000),
  buildFoundRow(8, 'To Love Ru', genres: ['Sci-Fi', 'Comedy']),
];
