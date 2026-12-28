import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/entry_status.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/row_labels.dart';

import '../support/library_rows.dart';

LibraryRow row({
  String name = 'Frieren',
  int watched = 4,
  int? episodes = 12,
  String? mediaType = 'tv',
  String? startDate = '2023-09-29',
  int? malId = 52991,
  bool hasDetails = true,
  int? seasonsDone,
  int? seasonsTotal,
  int? seasonNumber,
  EntryStatus status = EntryStatus.watching,
  int? aired,
  String airing = 'currently_airing',
}) => buildRow(
  'a',
  name: name,
  status: status,
  episodesWatched: watched,
  malId: malId,
  hasDetails: hasDetails,
  episodes: episodes,
  mediaType: mediaType,
  startDate: startDate,
  seasonsDone: seasonsDone,
  seasonsTotal: seasonsTotal,
  seasonNumber: seasonNumber,
  airedEpisodes: aired,
  airingStatus: airing,
);

void main() {
  test('a title on the air says how many episodes wait', () {
    expect(formatBehind(row(aired: 6)), '2 behind');
    expect(
      formatBehind(row(aired: 6, status: EntryStatus.rewatching)),
      '2 behind',
    );
    expect(describeLibraryRow(row(aired: 6), 'Frieren'), contains('2 behind'));
    expect(formatBehind(row(aired: 4)), isNull);
    expect(formatBehind(row()), isNull);
    expect(formatBehind(row(aired: 6, status: EntryStatus.onHold)), isNull);
    // out for good: nothing to keep up with
    expect(formatBehind(row(aired: 12, airing: 'finished_airing')), isNull);
    // years of weeks off are not in the count
    expect(formatBehind(row(aired: 1400, episodes: null)), isNull);
  });

  group('parts and year', () {
    test('empty parts are left out', () {
      expect(joinParts(['TV', null, '', '2023']), 'TV · 2023');
      expect(joinParts([null, '']), '');
    });

    test('the year is the front of a date, null with none', () {
      expect(formatYear('2023-10-06'), '2023');
      expect(formatYear('2023'), '2023');
      expect(formatYear('20'), isNull);
      expect(formatYear(null), isNull);
    });
  });

  group('type and year line', () {
    test('type and year', () {
      expect(_typeYear(row()), 'TV · 2023');
    });

    test('a year or a month alone still gives the year', () {
      expect(_typeYear(row(startDate: '2019')), 'TV · 2019');
      expect(_typeYear(row(startDate: '2019-04')), 'TV · 2019');
    });

    test('names for every type MAL gives', () {
      expect(_typeYear(row(mediaType: 'movie', startDate: null)), 'Movie');
      expect(_typeYear(row(mediaType: 'ova', startDate: null)), 'OVA');
      expect(_typeYear(row(mediaType: 'ona', startDate: null)), 'ONA');
      expect(
        _typeYear(row(mediaType: 'tv_special', startDate: null)),
        'TV Special',
      );
      expect(_typeYear(row(mediaType: 'special', startDate: null)), 'Special');
    });

    test('a missing part is left out, and nothing at all is empty', () {
      expect(_typeYear(row(mediaType: null)), '2023');
      expect(_typeYear(row(startDate: null)), 'TV');
      expect(_typeYear(row(mediaType: null, startDate: null)), '');
    });

    test('an unknown type is shown as MAL wrote it, capitalised', () {
      expect(_typeYear(row(mediaType: 'cm', startDate: null)), 'CM');
      expect(_typeYear(row(mediaType: 'music', startDate: null)), 'Music');
    });
  });

  group('progress', () {
    test('watched out of total', () {
      expect(_progress(row()), '4 / 12');
    });

    test('an unknown total is a question mark', () {
      expect(_progress(row(episodes: null)), '4 / ?');
      expect(_progress(row(episodes: 0)), '4 / ?');
      expect(_progress(row(watched: 0, episodes: null)), '0 / ?');
    });
  });

  group('type and when', () {
    test('the type and the year, ? with no date', () {
      expect(formatTypeWhen('tv', '2023-09-29', notAired: false), 'TV · 2023');
      expect(formatTypeWhen('tv', null, notAired: false), 'TV · ?');
      expect(formatTypeWhen(null, '2019', notAired: false), '2019');
    });

    test('a title not aired yet gives its whole date', () {
      expect(
        formatTypeWhen('movie', '2027-01-12', notAired: true),
        'Movie · 12 Jan 2027',
      );
    });
  });

  group('card count', () {
    test('on your list: watched out of the total, ? while it is unknown', () {
      expect(countCard(onList: true, watched: 9, total: 28), (
        done: '9',
        total: '28',
        unit: null,
      ));
      expect(countCard(onList: true, watched: 3), (
        done: '3',
        total: '?',
        unit: null,
      ));
    });

    test('airing and not on your list: the episodes out so far', () {
      expect(countCard(onList: false, total: 12, aired: 8), (
        done: '8',
        total: '12',
        unit: 'aired',
      ));
      expect(countCard(onList: false, aired: 8), (
        done: '8',
        total: '?',
        unit: 'aired',
      ));
    });

    test('otherwise the total, ? when MAL has none', () {
      expect(countCard(onList: false, total: 12), (
        done: null,
        total: '12',
        unit: 'ep',
      ));
      expect(countCard(onList: false), (done: null, total: '?', unit: 'ep'));
    });

    test('on your list, an airing title still shows your progress', () {
      expect(countCard(onList: true, watched: 5, total: 12, aired: 8), (
        done: '5',
        total: '12',
        unit: null,
      ));
    });

    test('a franchise row counts the episodes of its season', () {
      expect(
        countLibraryRow(
          row(
            watched: 4,
            episodes: 12,
            seasonsDone: 1,
            seasonsTotal: 3,
            seasonNumber: 2,
          ),
        ),
        (done: '4', total: '12', unit: null),
      );
    });
  });

  test('a completed row counts every episode, whatever was saved', () {
    expect(
      _progress(row(watched: 0, status: EntryStatus.completed)),
      '12 / 12',
    );
  });

  group('panel progress', () {
    test('a franchise names its season among those on your list', () {
      expect(
        formatPanelSeason(
          row(seasonsDone: 1, seasonsTotal: 3, seasonNumber: 2),
        ),
        'Season 2 of 3',
      );
      expect(
        formatPanelSeason(
          row(
            status: EntryStatus.completed,
            seasonsDone: 3,
            seasonsTotal: 3,
            seasonNumber: 3,
          ),
        ),
        'All 3 seasons',
      );
      expect(formatPanelSeason(row()), isNull);
    });
  });

  group('MAL score and when', () {
    test('the score with two decimals, ? when MAL has none', () {
      expect(formatMalScore(9.29), '9.29');
      expect(formatMalScore(8), '8.00');
      expect(formatMalScore(null), '?');
    });

    test('the year, ? when there is no date', () {
      expect(formatCardWhen('2023-09-29', notAired: false), '2023');
      expect(formatCardWhen('2019', notAired: false), '2019');
      expect(formatCardWhen(null, notAired: false), '?');
    });

    test('a title not aired yet gives as much of its date as MAL has', () {
      expect(formatCardWhen('2027-01-12', notAired: true), '12 Jan 2027');
      expect(formatCardWhen('2027-01', notAired: true), 'Jan 2027');
      expect(formatCardWhen(null, notAired: true), '?');
    });
  });

  group('title', () {
    test('the name, or the loading words when there is none', () {
      expect(_title(row()), 'Frieren');
      expect(_title(row(name: '')), 'Loading details');
    });
  });

  group('status words', () {
    test('one for every status', () {
      expect(EntryStatus.onHold.label, 'On hold');
      expect(EntryStatus.planned.label, 'Planned');
      expect({
        for (final s in EntryStatus.values) s.label,
      }, hasLength(EntryStatus.values.length));
    });
  });
}

String _typeYear(LibraryRow row) =>
    formatTypeYear(row.mediaType, row.startDate);

String _progress(LibraryRow row) {
  final count = countLibraryRow(row);
  return '${count.done} / ${count.total}';
}

String _title(LibraryRow row) => formatTitle(row.name);
