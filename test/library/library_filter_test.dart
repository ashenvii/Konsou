import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_row.dart';

LibraryRow row(
  String id, {
  String status = 'watching',
  String? airing,
  String? type,
  String? startDate,
  String? season,
  List<String> genres = const [],
  List<String> studios = const [],
  int watched = 0,
  int? episodes,
  int? aired,
  int? score,
  double? malScore,
  bool notes = false,
}) => LibraryRow(
  current: LibraryEntry(
    entryId: id,
    name: id,
    status: EntryStatus.parse(status),
    episodesWatched: watched,
    addedAt: 1,
    changedAt: 1,
    score: score,
    malScore: malScore,
    malId: 1,
    hasDetails: true,
    episodes: episodes,
    mediaType: type,
    startDate: startDate,
    airingStatus: airing,
    season: season,
    genres: genres,
    studios: studios,
    hasNotes: notes,
    airedEpisodes: aired,
  ),
  entryIds: [id],
  addedAt: 1,
  changedAt: 1,
);

List<String> ids(List<LibraryRow> rows) => [for (final r in rows) r.entryId];

void main() {
  final rows = [
    row(
      'frieren',
      airing: 'finished_airing',
      type: 'tv',
      startDate: '2023-09-29',
      season: 'fall',
      genres: ['Adventure', 'Fantasy'],
      studios: ['Madhouse'],
      watched: 10,
      episodes: 28,
      aired: 28,
      score: 10,
      malScore: 9.29,
    ),
    row(
      'dandadan',
      airing: 'currently_airing',
      type: 'tv',
      startDate: '2024-10-04',
      season: 'fall',
      genres: ['Action', 'Comedy'],
      studios: ['Science SARU'],
      watched: 5,
      episodes: 12,
      aired: 5,
      malScore: 8.5,
      notes: true,
    ),
    row(
      'lookback',
      status: 'plan_to_watch',
      airing: 'finished_airing',
      type: 'movie',
      startDate: '2024-06-28',
      season: 'summer',
      genres: ['Drama'],
      episodes: 1,
      aired: 1,
      score: 8,
      malScore: 8.6,
    ),
  ];

  test('no filter keeps every row', () {
    expect(filterRows(rows, const LibraryFilter()), rows);
  });

  test('picked values pass on any one of them', () {
    final filter = const LibraryFilter()
        .toggle(FilterField.genre, 'Drama')
        .toggle(FilterField.genre, 'Fantasy');
    expect(ids(filterRows(rows, filter)), ['frieren', 'lookback']);
  });

  test('fields narrow together', () {
    final filter = const LibraryFilter()
        .toggle(FilterField.season, 'Fall')
        .toggle(FilterField.type, 'TV')
        .toggle(FilterField.airing, 'Airing');
    expect(ids(filterRows(rows, filter)), ['dandadan']);
  });

  test('a range keeps what lies between, ends open', () {
    var filter = const LibraryFilter().withRange(
      FilterField.year,
      const FilterRange(from: 2024),
    );
    expect(ids(filterRows(rows, filter)), ['dandadan', 'lookback']);
    filter = filter.withRange(
      FilterField.malScore,
      const FilterRange(to: 8.55),
    );
    expect(ids(filterRows(rows, filter)), ['dandadan']);
  });

  test('a title with no value fails a range, and passes Unrated', () {
    final scored = const LibraryFilter().withRange(
      FilterField.yourScore,
      const FilterRange(from: 1),
    );
    expect(ids(filterRows(rows, scored)), ['frieren', 'lookback']);
    final unrated = const LibraryFilter().withRange(
      FilterField.yourScore,
      const FilterRange(unrated: true),
    );
    expect(ids(filterRows(rows, unrated)), ['dandadan']);
  });

  test('behind: watching with fewer seen than out, airing or finished', () {
    expect(isBehind(rows[0]), isTrue);
    expect(isBehind(rows[1]), isFalse);
    // planned is never behind
    expect(isBehind(row('p', status: 'plan_to_watch', aired: 3)), isFalse);
    expect(
      isBehind(row('r', status: 'rewatching', watched: 1, aired: 3)),
      isTrue,
    );
    expect(isBehind(row('u', watched: 1)), isFalse);
  });

  test('Other needs every picked value at once', () {
    final both = const LibraryFilter()
        .toggle(FilterField.other, behindOnEpisodes)
        .toggle(FilterField.other, hasNotes);
    expect(filterRows(rows, both), isEmpty);
    final notes = const LibraryFilter().toggle(FilterField.other, hasNotes);
    expect(ids(filterRows(rows, notes)), ['dandadan']);
  });

  test('a value counts what would show with the other filters on', () {
    final filter = const LibraryFilter()
        .toggle(FilterField.type, 'TV')
        .toggle(FilterField.genre, 'Drama');
    final genres = countFilterValues(rows, filter, FilterField.genre);
    // Drama itself is left out of its own count, Type is not
    expect(genres.firstWhere((g) => g.value == 'Drama').count, 0);
    expect(genres.firstWhere((g) => g.value == 'Fantasy').count, 1);
    final types = countFilterValues(rows, filter, FilterField.type);
    expect(types, [(value: 'Movie', count: 1), (value: 'TV', count: 0)]);
  });

  test('fixed lists keep their order and show values nobody has', () {
    final seasons = countFilterValues(
      rows,
      const LibraryFilter(),
      FilterField.season,
    );
    expect(seasons, [
      (value: 'Winter', count: 0),
      (value: 'Spring', count: 0),
      (value: 'Summer', count: 1),
      (value: 'Fall', count: 2),
    ]);
  });

  test('the slider reaches from the smallest value to the largest', () {
    expect(readFilterReach(rows, FilterField.year), (min: 2023, max: 2024));
    expect(readFilterReach(rows, FilterField.yourScore), (min: 1, max: 10));
    final mal = readFilterReach(rows, FilterField.malScore);
    expect(mal.min, closeTo(8.5, 0.001));
    expect(mal.max, closeTo(9.3, 0.001));
  });

  test('the dropdown reads what is set', () {
    const none = LibraryFilter();
    expect(formatFilterSummary(none, FilterField.genre), 'Any');
    final three = none
        .toggle(FilterField.genre, 'Action')
        .toggle(FilterField.genre, 'Drama')
        .toggle(FilterField.genre, 'Comedy');
    expect(formatFilterSummary(three, FilterField.genre), 'Action, Drama +1');
    String range(FilterRange r) => formatFilterSummary(
      none.withRange(FilterField.year, r),
      FilterField.year,
    );
    expect(range(const FilterRange(from: 2010, to: 2020)), '2010 to 2020');
    expect(range(const FilterRange(from: 2010)), '2010 or more');
    expect(range(const FilterRange(to: 2010)), '2010 or less');
    expect(range(const FilterRange(from: 2010, to: 2010)), '2010');
    expect(range(const FilterRange(unrated: true)), 'Unrated');
  });

  test('taking back the last value turns the field off', () {
    final on = const LibraryFilter().toggle(FilterField.type, 'TV');
    expect(on.count, 1);
    final off = on.toggle(FilterField.type, 'TV');
    expect(off.isEmpty, isTrue);
    expect(off, const LibraryFilter());
  });

  test('a MAL score snaps to its 0.05 steps', () {
    expect(snapFilterNumber(FilterField.malScore, 8.43), 8.45);
    expect(snapFilterNumber(FilterField.year, 2010.4), 2010);
  });
}
