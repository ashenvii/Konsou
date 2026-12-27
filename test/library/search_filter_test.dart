import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_filter.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/search_filter.dart';

LibraryRow _title({
  List<String> genres = const [],
  List<String> studios = const [],
  String? source,
  String? age,
  int? seconds,
  int? episodes,
  int? members,
  int? score,
  bool isListed = false,
  List<String> forYou = const [],
}) {
  final entry = LibraryEntry(
    entryId: 'a',
    name: 'A',
    status: EntryStatus.planned,
    episodesWatched: 0,
    addedAt: 0,
    changedAt: 0,
    genres: genres,
    studios: studios,
    source: source,
    ageRating: age,
    secondsPerEpisode: seconds,
    episodes: episodes,
    members: members,
    score: score,
    isListed: isListed,
    forYou: forYou,
  );
  return LibraryRow(
    current: entry,
    entryIds: const ['a'],
    addedAt: 0,
    changedAt: 0,
  );
}

void main() {
  const none = LibraryFilter();
  final now = DateTime(2026, 12, 27);

  bool passes(LibraryRow row, FilterField field, Set<String> values) =>
      buildFilterTest(none.withPicked(field, values))(row);

  test(
    'time to finish goes by the whole length, and needs both halves of it',
    () {
      LibraryRow run(int episodes, int minutes) =>
          _title(episodes: episodes, seconds: minutes * 60);
      void expectTime(LibraryRow row, String value) =>
          expect(passes(row, FilterField.timeToFinish, {value}), isTrue);
      expectTime(run(1, 120), 'Up to 2 hours');
      expectTime(run(12, 24), '2 to 6 hours');
      expectTime(run(24, 24), '6 to 12 hours');
      expectTime(run(50, 24), '12 to 25 hours');
      expectTime(run(1100, 24), 'Over 25 hours');
      for (final row in [
        _title(episodes: 12),
        _title(seconds: 1440),
        run(12, 0),
      ]) {
        for (final value in [
          'Up to 2 hours',
          '2 to 6 hours',
          '6 to 12 hours',
          '12 to 25 hours',
          'Over 25 hours',
        ]) {
          expect(passes(row, FilterField.timeToFinish, {value}), isFalse);
        }
      }
    },
  );

  test('episode length, popularity, age and source read what MAL sends', () {
    void expectOnly(LibraryRow row, FilterField field, String value) {
      final offer = buildSearchOffer(now);
      final fits = [
        for (final each in offer.listValues(const [], none, field))
          if (passes(row, field, {each.value})) each.value,
      ];
      expect(fits, [value]);
    }

    const length = FilterField.episodeLength;
    expectOnly(_title(seconds: 180), length, 'Under 10 min');
    expectOnly(_title(seconds: 600), length, '10 to 19 min');
    expectOnly(_title(seconds: 1440), length, '20 to 30 min');
    expectOnly(_title(seconds: 2820), length, 'Over 30 min');
    const members = FilterField.popularity;
    expectOnly(_title(members: 3900000), members, 'Over 1 million');
    expectOnly(_title(members: 1000000), members, '100,000 to 1 million');
    expectOnly(_title(members: 10000), members, '10,000 to 100,000');
    expectOnly(_title(members: 9999), members, 'Under 10,000');
    expectOnly(_title(age: 'pg_13'), FilterField.ageRating, 'PG-13');
    expectOnly(_title(age: 'r+'), FilterField.ageRating, 'R+');
    expectOnly(
      _title(source: 'light_novel'),
      FilterField.source,
      'Light novel',
    );
    expectOnly(
      _title(source: '4_koma_manga'),
      FilterField.source,
      '4 koma manga',
    );
  });

  test('Without genre leaves out a title with any of them', () {
    const without = FilterField.without;
    final show = _title(genres: ['Action', 'Harem']);
    expect(passes(show, without, {'Harem', 'Kids'}), isFalse);
    expect(passes(show, without, {'Kids'}), isTrue);
    // a title MAL gave no genre has none of them
    expect(passes(_title(), without, {'Kids'}), isTrue);
  });

  test('Your list tells a title on it from one found', () {
    const list = FilterField.list;
    expect(passes(_title(isListed: true), list, {onYourList}), isTrue);
    expect(passes(_title(), list, {onYourList}), isFalse);
    expect(passes(_title(), list, {notOnYourList}), isTrue);
  });

  test('a studio is rated high from three scored titles at 8 on average', () {
    LibraryEntry scored(String studio, int? score) =>
        _title(studios: [studio], score: score).current;
    expect(
      findLikedStudios([
        for (final score in [7, 8, 9]) scored('Good', score),
        for (final score in [7, 8, 8]) scored('Fair', score),
        for (final score in [10, 10, null]) scored('Few', score),
      ]),
      {'Good'},
    );
  });

  test('a quick key sets the same filter as the panel and comes off again', () {
    final movies = QuickFilter.movie.press(none);
    expect(movies, none.toggle(FilterField.type, 'Movie'));
    final mine = QuickFilter.mine.press(movies);
    expect(mine.pickedIn(FilterField.type), {'Movie'});
    expect(QuickFilter.mine.isOn(mine), isTrue);
    // one type takes the place of another
    expect(QuickFilter.tv.press(mine).pickedIn(FilterField.type), {'TV'});
    expect(QuickFilter.movie.press(movies).isEmpty, isTrue);
    expect(QuickFilter.all.isOn(mine), isFalse);
    expect(QuickFilter.all.press(mine).isEmpty, isTrue);
    expect(QuickFilter.all.isOn(none), isTrue);
  });

  test('every filter of a search has something to set', () {
    final offer = buildSearchOffer(now);
    for (final field in searchGroups.expand((group) => group.fields)) {
      if (isRangeFilter(field)) {
        final reach = offer.readReach(const [], field);
        expect(reach.max, greaterThan(reach.min), reason: field.name);
      } else {
        expect(offer.listValues(const [], none, field), isNotEmpty);
      }
    }
    // the studios of your own list stand among the common ones, once each
    final studios = [
      for (final one in buildSearchOffer(
        now,
        studios: ['Bones', 'aaa studio'],
      ).listValues(const [], none, FilterField.studio))
        one.value,
    ];
    expect(studios.take(2), ['8bit', 'A-1 Pictures']);
    expect(studios.indexOf('aaa studio'), inInclusiveRange(2, 6));
    expect(studios.where((name) => name == 'Bones'), hasLength(1));
  });

  group('where a search looks', () {
    SearchSource? plan(
      LibraryFilter filter, {
      bool typed = false,
      SearchOrder order = SearchOrder.top,
    }) => planSearch(typed: typed, filter: filter, order: order, now: now);
    LibraryFilter years(num? from, num? to) =>
        none.withRange(FilterField.year, FilterRange(from: from, to: to));

    test('words ask by name, the list alone asks nothing', () {
      expect(plan(none, typed: true), const WordSource());
      final mine = QuickFilter.mine.press(none);
      expect(plan(mine), isNull);
      expect(plan(mine, typed: true), isNull);
      // both picked is every title
      expect(
        plan(mine.toggle(FilterField.list, notOnYourList)),
        const RankedSource('bypopularity'),
      );
    });

    test('a list of MAL\'s that holds the most of them', () {
      final action = none.toggle(FilterField.genre, 'Action');
      expect(plan(action), const RankedSource('bypopularity'));
      expect(plan(action, order: SearchOrder.score), const RankedSource('all'));
      final ova = QuickFilter.ova.press(none);
      expect(plan(ova), const RankedSource('bypopularity'));
      expect(plan(ova, order: SearchOrder.score), const RankedSource('ova'));
      const airing = FilterField.airing;
      expect(
        plan(none.toggle(airing, 'Not yet aired')),
        const RankedSource('upcoming'),
      );
      expect(plan(none.toggle(airing, 'Airing')), const RankedSource('airing'));
      expect(
        plan(none.toggle(airing, 'Finished')),
        const RankedSource('bypopularity'),
      );
    });

    test('one year and a season ask for that season', () {
      final spring = years(2024, 2024).toggle(FilterField.season, 'Spring');
      expect(plan(spring), const SeasonSource([(year: 2024, quarter: 1)]));
      expect(plan(years(2024, 2024)), const RankedSource('bypopularity'));
      expect(getSeasonName((year: 2024, quarter: 1)), 'spring');
      expect(formatAnimeSeason((year: 2024, quarter: 1)), 'Spring 2024');
    });

    test('Newest goes back season by season from this one', () {
      SeasonSource seasons(LibraryFilter filter) =>
          plan(filter, order: SearchOrder.newest)! as SeasonSource;
      expect(seasons(none).seasons.take(5), [
        (year: 2026, quarter: 3),
        (year: 2026, quarter: 2),
        (year: 2026, quarter: 1),
        (year: 2026, quarter: 0),
        (year: 2025, quarter: 3),
      ]);
      expect(seasons(years(2025, 2025)).seasons, hasLength(4));
      expect(seasons(years(null, 2020)).seasons.first, (
        year: 2020,
        quarter: 3,
      ));
      expect(seasons(years(2025, null)).seasons.last, (year: 2025, quarter: 0));
      expect(
        seasons(years(2025, 2026).toggle(FilterField.season, 'Fall')).seasons,
        [(year: 2026, quarter: 3), (year: 2025, quarter: 3)],
      );
    });

    test('Newest goes on to what is still to come where that is asked', () {
      SeasonSource seasons(LibraryFilter filter) =>
          plan(filter, order: SearchOrder.newest)! as SeasonSource;
      final ahead = seasons(years(2027, null)).seasons;
      expect(ahead.first, (year: 2027, quarter: 3));
      expect(ahead, hasLength(4));
      final both = none.withPicked(FilterField.airing, {
        'Airing',
        'Not yet aired',
      });
      expect(seasons(both).seasons.first, (year: 2027, quarter: 3));
    });

    test('what MAL does not rank is not looked for by rank', () {
      SearchSource? byScore(FilterField field, Set<String> values) =>
          plan(none.withPicked(field, values), order: SearchOrder.score);
      const popular = RankedSource('bypopularity');
      expect(byScore(FilterField.type, {'Music', 'CM'}), popular);
      expect(byScore(FilterField.ageRating, {'Rx'}), popular);
      expect(byScore(FilterField.type, {'Music', 'TV'}), isNot(popular));
      expect(byScore(FilterField.ageRating, {'Rx', 'R+'}), isNot(popular));
    });

    test('the franchises on your list are saved here', () {
      const forYou = FilterField.forYou;
      final series = none.toggle(forYou, inYourFranchise);
      expect(plan(series), const FranchiseSource());
      expect(
        plan(series.toggle(forYou, byLikedStudio)),
        const RankedSource('bypopularity'),
      );
    });
  });

  test('the season of a day, and the one after it', () {
    expect(findSeason(DateTime(2026, 12, 31)), (year: 2026, quarter: 3));
    expect(findSeason(DateTime(2027)), (year: 2027, quarter: 0));
    expect(findNextSeason((year: 2026, quarter: 3)), (year: 2027, quarter: 0));
    expect(findNextSeason((year: 2026, quarter: 1)), (year: 2026, quarter: 2));
  });
}
