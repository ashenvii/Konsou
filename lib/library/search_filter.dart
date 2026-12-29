import 'dart:math';

import '../library/library_view.dart';
import 'common_studios.dart';
import 'library_filter.dart';
import 'library_row.dart';
import 'row_labels.dart';

/// How a search orders what it found.
enum SearchOrder {
  /// The best match for the words typed, else the most popular first.
  top,
  score,
  newest;

  String getLabel({required bool typed}) => switch (this) {
    top => typed ? 'Best match' : 'Popular',
    score => 'MAL score',
    newest => 'Newest',
  };
}

/// Every filter of a search over all anime, by what they ask, with your own
/// list first.
const searchGroups = [
  (name: 'You', fields: [FilterField.list, FilterField.forYou]),
  (
    name: 'When',
    fields: [FilterField.airing, FilterField.season, FilterField.year],
  ),
  (
    name: 'Kind',
    fields: [
      FilterField.type,
      FilterField.genre,
      FilterField.without,
      FilterField.studio,
      FilterField.source,
      FilterField.ageRating,
    ],
  ),
  (
    name: 'Length',
    fields: [
      FilterField.timeToFinish,
      FilterField.episodeLength,
      FilterField.episodes,
    ],
  ),
  (name: 'Liked', fields: [FilterField.malScore, FilterField.popularity]),
];

/// The first year MAL has a season of its own for in its archive.
const firstSearchYear = 1917;

const _types = [
  'TV',
  'Movie',
  'OVA',
  'ONA',
  'Special',
  'TV Special',
  'Music',
  'CM',
  'PV',
];

// the names MAL gave its genres, themes and demographics over 5,100 titles
// from every part of its list, 2026-12-27
const _genres = [
  'Action',
  'Adult Cast',
  'Adventure',
  'Anthropomorphic',
  'Avant Garde',
  'Award Winning',
  'Boys Love',
  'CGDCT',
  'Childcare',
  'Combat Sports',
  'Comedy',
  'Crossdressing',
  'Delinquents',
  'Detective',
  'Drama',
  'Ecchi',
  'Educational',
  'Erotica',
  'Fantasy',
  'Gag Humor',
  'Girls Love',
  'Gore',
  'Gourmet',
  'Harem',
  'Hentai',
  'High Stakes Game',
  'Historical',
  'Horror',
  'Idols (Female)',
  'Idols (Male)',
  'Isekai',
  'Iyashikei',
  'Josei',
  'Kids',
  'Love Polygon',
  'Love Status Quo',
  'Magical Sex Shift',
  'Mahou Shoujo',
  'Martial Arts',
  'Mecha',
  'Medical',
  'Military',
  'Music',
  'Mystery',
  'Mythology',
  'Organized Crime',
  'Otaku Culture',
  'Parody',
  'Performing Arts',
  'Pets',
  'Psychological',
  'Racing',
  'Reincarnation',
  'Reverse Harem',
  'Romance',
  'Samurai',
  'School',
  'Sci-Fi',
  'Seinen',
  'Shoujo',
  'Shounen',
  'Showbiz',
  'Slice of Life',
  'Space',
  'Sports',
  'Strategy Game',
  'Super Power',
  'Supernatural',
  'Survival',
  'Suspense',
  'Team Sports',
  'Time Travel',
  'Urban Fantasy',
  'Vampire',
  'Video Game',
  'Villainess',
  'Visual Arts',
  'Workplace',
];

// as formatSource writes what MAL gave for the same titles
const _sources = [
  'Manga',
  'Light novel',
  'Original',
  'Game',
  'Visual novel',
  'Web manga',
  'Web novel',
  'Novel',
  '4 koma manga',
  'Card game',
  'Book',
  'Picture book',
  'Music',
  'Radio',
  'Mixed media',
  'Other',
];

/// What a search's filters offer. What it looks through is never whole, so
/// the values are the ones MAL has, without a count, and the ranges reach as
/// far as MAL's list does. [studios] are the ones on the user's own list, which
/// stand among the common ones.
FilterOffer buildSearchOffer(
  DateTime now, {
  Iterable<String> studios = const [],
}) => FilterOffer(
  groups: searchGroups,
  counts: false,
  values: {
    FilterField.type: _types,
    FilterField.genre: _genres,
    FilterField.without: _genres,
    FilterField.studio: {...commonStudios, ...studios}.toList()
      ..sort((a, b) => foldTitle(a).compareTo(foldTitle(b))),
    FilterField.source: _sources,
  },
  reaches: {
    FilterField.year: (min: 1960, max: now.year + 1),
    FilterField.episodes: (min: 1, max: 100),
    FilterField.malScore: scoreReach,
  },
);

/// The keys beside a phone's search field: the filters used most, one press
/// each. They set the same filter the panel does.
enum QuickFilter {
  all('All'),
  mine('My list', FilterField.list, onYourList),
  tv('TV', FilterField.type, 'TV'),
  movie('Movie', FilterField.type, 'Movie'),
  ova('OVA', FilterField.type, 'OVA');

  const QuickFilter(this.label, [this.field, this.value]);

  final String label;

  /// What it sets, or null for the one that clears every filter.
  final FilterField? field;
  final String? value;

  bool isOn(LibraryFilter filter) => switch (field) {
    null => filter.isEmpty,
    final field => filter.pickedIn(field).contains(value),
  };

  /// [filter] after a press: a key that is on comes off, and one of the types
  /// takes the place of another. The one for no filter clears them all.
  LibraryFilter press(LibraryFilter filter) => switch (field) {
    null => const LibraryFilter(),
    final field when isOn(filter) => filter.withPicked(
      field,
      {...filter.pickedIn(field)}..remove(value),
    ),
    final field => filter.withPicked(field, {value!}),
  };
}

/// Where a search looks for titles.
sealed class SearchSource {
  const SearchSource();
}

/// MAL's titles for the words typed.
class WordSource extends SearchSource {
  const WordSource();
}

/// MAL's name for its list of the titles most people have.
const popularRanking = 'bypopularity';

/// One of MAL's ranked lists, a part at a time.
class RankedSource extends SearchSource {
  const RankedSource(this.ranking);

  /// MAL's name for the list: bypopularity, all, airing.
  final String ranking;

  @override
  bool operator ==(Object other) =>
      other is RankedSource && other.ranking == ranking;

  @override
  int get hashCode => ranking.hashCode;
}

/// Everything that began in [seasons], one season at a time.
class SeasonSource extends SearchSource {
  const SeasonSource(this.seasons);

  /// Newest first.
  final List<AnimeSeason> seasons;

  @override
  bool operator ==(Object other) =>
      other is SeasonSource &&
      other.seasons.length == seasons.length &&
      seasons.indexed.every((one) => other.seasons[one.$1] == one.$2);

  @override
  int get hashCode => Object.hashAll(seasons);
}

/// The titles saved here from every franchise on the list. Nothing is
/// asked online.
class FranchiseSource extends SearchSource {
  const FranchiseSource();
}

/// A season as MAL counts them.
typedef AnimeSeason = ({int year, int quarter});

const _seasonNames = ['winter', 'spring', 'summer', 'fall'];

/// MAL's name for [season]'s part of the year.
String getSeasonName(AnimeSeason season) => _seasonNames[season.quarter];

/// "Fall 2026".
String formatAnimeSeason(AnimeSeason season) =>
    '${capitalise(getSeasonName(season))} ${season.year}';

/// The season [day] is in.
AnimeSeason findSeason(DateTime day) =>
    (year: day.year, quarter: (day.month - 1) ~/ 3);

/// The season after [season].
AnimeSeason findNextSeason(AnimeSeason season) =>
    season.quarter == _seasonNames.length - 1
    ? (year: season.year + 1, quarter: 0)
    : (year: season.year, quarter: season.quarter + 1);

/// Those of [pages] that began in [season]. MAL's list of a season has what
/// went on in it too, which has a season of its own.
List<Map<String, dynamic>> filterBegan(
  List<Map<String, dynamic>> pages,
  AnimeSeason season,
) {
  final name = getSeasonName(season);
  return [
    for (final page in pages)
      if (page['start_season'] case {'year': final year, 'season': final part}
          when year == season.year && part == name)
        page,
  ];
}

/// Where to look for [filter]'s titles, or null when the list has them all.
/// MAL can be asked for words, a season or a ranked list, and for nothing
/// else, so everything else is narrowed here from the answer that holds the
/// most of them.
SearchSource? planSearch({
  required bool typed,
  required LibraryFilter filter,
  required SearchOrder order,
  required DateTime now,
}) {
  if (isListOnly(filter)) return null;
  if (typed) return const WordSource();
  final forYou = filter.pickedIn(FilterField.forYou);
  if (forYou.contains(inYourFranchise) && forYou.length == 1) {
    return const FranchiseSource();
  }
  final airing = filter.pickedIn(FilterField.airing);
  if (airing.length == 1) {
    if (airing.contains('Not yet aired')) return const RankedSource('upcoming');
    if (airing.contains('Airing')) return const RankedSource('airing');
  }
  final year = filter.rangeOf(FilterField.year);
  final picked = {
    for (final name in filter.pickedIn(FilterField.season))
      _seasonNames.indexOf(name.toLowerCase()),
  };
  final oneYear = year.from != null && year.from == year.to;
  if (order == SearchOrder.newest || (oneYear && picked.isNotEmpty)) {
    final first = year.from?.toInt() ?? firstSearchYear;
    // what is still to come only where it is asked for
    final ahead = first > now.year || airing.contains('Not yet aired');
    final asked = year.to?.toInt() ?? (ahead ? max(first, now.year + 1) : null);
    final last = asked == null
        ? findSeason(now)
        : (year: asked, quarter: _seasonNames.length - 1);
    return SeasonSource([
      for (var at = last.year; at >= first; at--)
        for (
          var quarter = at == last.year
              ? last.quarter
              : _seasonNames.length - 1;
          quarter >= 0;
          quarter--
        )
          if (picked.isEmpty || picked.contains(quarter))
            (year: at, quarter: quarter),
    ]);
  }
  final types = filter.pickedIn(FilterField.type);
  final ages = filter.pickedIn(FilterField.ageRating);
  // MAL ranks none of these, so by score they come after all the rest
  final isUnranked =
      types.isNotEmpty && _unrankedTypes.containsAll(types) ||
      ages.length == 1 && ages.contains('Rx');
  if (order == SearchOrder.score && !isUnranked) {
    return RankedSource(
      types.length == 1 ? _rankings[types.single] ?? 'all' : 'all',
    );
  }
  return const RankedSource(popularRanking);
}

const _unrankedTypes = {'Music', 'CM', 'PV'};

const _rankings = {
  'TV': 'tv',
  'Movie': 'movie',
  'OVA': 'ova',
  'Special': 'special',
};

/// The order of two titles of one answer, what is not known last.
int compareFound(SearchOrder order, LibraryEntry first, LibraryEntry second) {
  int highest<T extends Comparable<Object?>>(T? one, T? other) {
    if (one == null || other == null) {
      return one == other ? 0 : (one == null ? 1 : -1);
    }
    return other.compareTo(one);
  }

  final byOrder = switch (order) {
    SearchOrder.top => highest(first.members, second.members),
    SearchOrder.score => highest(first.malScore, second.malScore),
    SearchOrder.newest => highest(first.startDate, second.startDate),
  };
  return byOrder != 0 || order == SearchOrder.top
      ? byOrder
      : highest(first.members, second.members);
}

/// The studios the user rates high: [_likedTitles] of their titles scored or
/// more, [likedScore] on average or better.
Set<String> findLikedStudios(Iterable<LibraryEntry> entries) {
  final scores = <String, List<int>>{};
  for (final entry in entries) {
    final score = entry.score;
    if (score == null) continue;
    for (final studio in entry.studios) {
      (scores[studio] ??= []).add(score);
    }
  }
  return {
    for (final MapEntry(key: studio, value: given) in scores.entries)
      if (given.length >= _likedTitles &&
          given.reduce((sum, score) => sum + score) >=
              given.length * likedScore)
        studio,
  };
}

const _likedTitles = 3;

/// The least of the user's own scores that says they liked a title.
const likedScore = 8;

/// Whether [filter] leaves only titles on the list.
bool isListOnly(LibraryFilter filter) {
  final list = filter.pickedIn(FilterField.list);
  return list.length == 1 && list.contains(onYourList);
}
