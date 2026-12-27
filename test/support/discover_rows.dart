import 'package:konsou/app/discover_providers.dart';
import 'package:konsou/discover/shelf.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/quick_search.dart';
import 'package:konsou/library/search_filter.dart';
import 'package:konsou/library/title_language.dart';

const _names = [
  'Natsume Yuujinchou',
  'Kino no Tabi: The Beautiful World',
  'Yokohama Kaidashi Kikou',
  'Youjo Shachou no Nichijou to Bouken: The Very Long Name of an Anime',
  'Barakamon',
  'Haibane Renmei',
  'Totoro',
  'Sousou no Frieren 2nd Season',
  'Hakumei to Mikochi',
  'K',
  'Girls und Panzer der Film',
  'Aria the Animation',
];

/// The MAL id of the first of the titles [buildDiscoverRows] makes.
const firstDiscoverId = 500;

/// [count] titles as MAL's lists give them, long and short names among them.
List<QuickRow> buildDiscoverRows(
  int count, {
  int from = 0,
  String airing = 'finished_airing',
}) => [
  for (var i = from; i < from + count; i++)
    buildQuickRowFromPage({
      'id': firstDiscoverId + i,
      'title': _names[i % _names.length],
      'media_type': i % 5 == 4 ? 'movie' : 'tv',
      'mean': airing == 'not_yet_aired' || i % 7 == 6 ? null : 9.12 - i / 50,
      'status': airing,
      'start_date': airing == 'not_yet_aired' ? '2027-01-12' : '2012-04-03',
      'num_episodes': i % 4 == 3 ? 0 : 12 + i,
      'num_list_users': 3456789 ~/ (i + 1),
      'studios': [
        {'name': i.isEven ? 'Bones' : 'Madhouse'},
      ],
    }, TitleLanguage.romaji),
];

/// A title the shelves go by.
LibraryEntry buildLikedEntry(String id, String name, {int? score = 9}) =>
    LibraryEntry(
      entryId: id,
      name: name,
      status: EntryStatus.completed,
      episodesWatched: 26,
      addedAt: 0,
      changedAt: 0,
      malId: id.hashCode,
      score: score,
    );

/// For you with every kind of shelf.
ForYouState buildForYou({bool failed = false}) {
  final after = buildDiscoverRows(10);
  return ForYouState(
    asking: false,
    knowsYou: true,
    failed: failed,
    shelves: [
      AfterShelf(
        after,
        liked: buildLikedEntry('a', 'Mushishi'),
        users: {
          for (final (i, row) in after.indexed)
            if (i < 9) row.malId!: i == 8 ? '1 user' : '${96 - i * 9} users',
        },
      ),
      AfterShelf(
        buildDiscoverRows(4, from: 10),
        liked: buildLikedEntry(
          'b',
          'Kusuriya no Hitorigoto: The Apothecary Diaries 2nd Season',
          score: null,
        ),
        users: const {},
      ),
      StudioShelf(
        buildDiscoverRows(12, from: 20),
        studios: const {'Bones', 'Madhouse'},
      ),
      PopularShelf(buildDiscoverRows(15, from: 40)),
    ],
  );
}

/// This season, the next one and the three ranked lists. [failed] is MAL out
/// of reach, with what was saved still there.
Map<SearchSource, MalListState> buildDiscoverLists({bool failed = false}) {
  final season = findSeason(DateTime.now());
  MalListState show(List<QuickRow> rows) => MalListState(
    rows: rows,
    asking: false,
    failed: failed,
    fetchedAt: DateTime.now().subtract(const Duration(days: 1)),
  );
  return {
    SeasonSource([season]): show(
      buildDiscoverRows(64, airing: 'currently_airing'),
    ),
    SeasonSource([findNextSeason(season)]): show(
      buildDiscoverRows(23, from: 70, airing: 'not_yet_aired'),
    ),
    for (final (i, list) in TopList.values.indexed)
      RankedSource(list.ranking): show(buildDiscoverRows(20, from: i * 3)),
  };
}
