import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/library_row.dart';
import 'package:konsou/library/watching_titles.dart';

import '../support/library_rows.dart';

void main() {
  // 23:00 in Japan on Friday 2 October is 14:00 UTC, so by now episode 7 is
  // out since the day before
  final now = DateTime.utc(2026, 11, 14, 14);

  LibraryRow airing(
    String id, {
    int watched = 0,
    String? start = '2026-10-02',
    String? time = '23:00',
    int? episodes = 12,
    String type = 'tv',
    int changedAt = 0,
  }) => buildRow(
    id,
    malId: 1,
    episodesWatched: watched,
    episodes: episodes,
    airingStatus: 'currently_airing',
    mediaType: type,
    startDate: start,
    broadcastTime: time,
    changedAt: changedAt,
  );

  LibraryRow finished(String id, {int watched = 3, int changedAt = 0}) =>
      buildRow(
        id,
        malId: 1,
        episodesWatched: watched,
        episodes: 24,
        airingStatus: 'finished_airing',
        mediaType: 'tv',
        changedAt: changedAt,
      );

  WatchingPlace place(LibraryRow row) => placeWatching(row, now).place;

  test('a title is ready until every episode that is out is watched', () {
    expect(place(airing('a', watched: 6)), WatchingPlace.ready);
    expect(place(airing('a', watched: 7)), WatchingPlace.coming);
    expect(place(finished('a')), WatchingPlace.ready);
    expect(place(finished('a', watched: 24)), WatchingPlace.seen);
  });

  test('it knows when the last episode came and when the next one does', () {
    final title = placeWatching(airing('a', watched: 7), now);
    expect(title.aired, 7);
    expect(title.lastAt, DateTime.utc(2026, 11, 13, 14));
    expect(title.nextAt, DateTime.utc(2026, 11, 20, 14));
  });

  test('a title moves to ready the moment its next episode is out', () {
    final row = airing('a', watched: 7);
    final out = DateTime.utc(2026, 11, 20, 14);
    expect(
      placeWatching(row, out.subtract(const Duration(minutes: 1))).place,
      WatchingPlace.coming,
    );
    expect(placeWatching(row, out).place, WatchingPlace.ready);
  });

  test('up to date with no time for the next one has no date', () {
    expect(place(airing('a', watched: 7, time: null)), WatchingPlace.undated);
    LibraryRow notAired(String start) => buildRow(
      'n',
      malId: 1,
      episodes: 12,
      airingStatus: 'not_yet_aired',
      mediaType: 'tv',
      isNotAired: true,
      startDate: start,
      broadcastTime: '23:00',
    );
    expect(place(notAired('2027-01')), WatchingPlace.undated);
    expect(place(notAired('2027-01-08')), WatchingPlace.coming);
    // its day went by and MAL does not say it has begun
    expect(place(notAired('2026-11-01')), WatchingPlace.undated);
  });

  test('where the episodes out cannot be told, it stays ready', () {
    expect(place(buildRow('not linked')), WatchingPlace.ready);
    expect(place(airing('ona', type: 'ona', watched: 4)), WatchingPlace.ready);
    // twenty years without a total: weeks off make the count a guess
    final long = airing(
      'long',
      start: '2006-10-06',
      episodes: null,
      watched: 1040,
    );
    expect(placeWatching(long, now).aired, isNull);
    expect(place(long), WatchingPlace.ready);
  });

  test('ready has the newest episode first, then what was changed last', () {
    final titles = groupWatching([
      finished('old', changedAt: 1),
      finished('recent', changedAt: 9),
      airing('monday', start: '2026-10-05'),
      airing('friday'),
      airing('up to date', watched: 7),
      airing('sooner', start: '2026-10-05', watched: 6),
      finished('done', watched: 24),
    ], now);
    List<String> ids(List<WatchingTitle> titles) => [
      for (final title in titles) title.row.entryId,
    ];
    expect(ids(titles.ready), ['friday', 'monday', 'recent', 'old']);
    expect(ids(titles.coming), ['sooner', 'up to date']);
    expect(ids(titles.undated), isEmpty);
    expect(ids(titles.seen), ['done']);
  });
}
