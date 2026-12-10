import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/aired_episodes.dart';

void main() {
  int? count(
    DateTime now, {
    String airing = 'currently_airing',
    String type = 'tv',
    String? start = '2026-10-02',
    String? time = '23:00',
    int? total = 12,
  }) => countAiredEpisodes(
    airingStatus: airing,
    mediaType: type,
    startDate: start,
    broadcastTime: time,
    total: total,
    now: now,
  );

  test('one episode a week from the first broadcast, in Japan time', () {
    // 23:00 in Japan on 2 October is 14:00 UTC
    expect(count(DateTime.utc(2026, 10, 2, 13, 59)), 0);
    expect(count(DateTime.utc(2026, 10, 2, 14)), 1);
    expect(count(DateTime.utc(2026, 10, 9, 13, 59)), 1);
    expect(count(DateTime.utc(2026, 10, 9, 14)), 2);
    expect(count(DateTime.utc(2026, 11, 14)), 7);
  });

  test('never more than the total', () {
    expect(count(DateTime.utc(2027, 6, 1)), 12);
    expect(count(DateTime.utc(2027, 6, 1), total: null), 35);
  });

  test('no broadcast time counts from midnight in Japan', () {
    expect(count(DateTime.utc(2026, 10, 1, 15), time: null), 1);
    expect(count(DateTime.utc(2026, 10, 1, 14, 59), time: null), 0);
  });

  test('nothing has aired of a title not aired yet', () {
    expect(count(DateTime.utc(2026, 11, 14), airing: 'not_yet_aired'), 0);
  });

  test('cannot be told for a finished title, another type or a loose date', () {
    final now = DateTime.utc(2026, 11, 14);
    expect(count(now, airing: 'finished_airing'), isNull);
    expect(count(now, type: 'ona'), isNull);
    expect(count(now, start: '2026-10'), isNull);
    expect(count(now, start: null), isNull);
  });

  group('the next episode', () {
    // as the airing tag reads it: the episodes out, then the next one
    DateTime? next(
      DateTime now, {
      String airing = 'currently_airing',
      String type = 'tv',
      String? start = '2026-10-02',
      String? time = '23:00',
      int? total = 12,
    }) {
      final aired = count(
        now,
        airing: airing,
        type: type,
        start: start,
        time: time,
        total: total,
      );
      return aired == null
          ? null
          : findNextEpisode(
              aired: aired,
              startDate: start,
              broadcastTime: time,
              total: total,
            );
    }

    test('a week after the last one out, at the broadcast time', () {
      // 23:00 in Japan is 14:00 UTC; episode 7 came out on 13 November
      expect(next(DateTime.utc(2026, 11, 14)), DateTime.utc(2026, 11, 20, 14));
      // the minute an episode is out, the next one is a week on
      expect(
        next(DateTime.utc(2026, 11, 20, 14)),
        DateTime.utc(2026, 11, 27, 14),
      );
      expect(
        next(DateTime.utc(2026, 11, 20, 13, 59)),
        DateTime.utc(2026, 11, 20, 14),
      );
    });

    test('a broadcast past midnight in Japan is the day before in UTC', () {
      expect(
        next(DateTime.utc(2026, 10, 3), time: '01:30'),
        DateTime.utc(2026, 10, 8, 16, 30),
      );
    });

    test('none once the last episode is out', () {
      expect(next(DateTime.utc(2026, 12, 18, 14)), isNull);
      expect(next(DateTime.utc(2026, 12, 18, 13, 59)), isNotNull);
    });

    test('with no total the weeks go on', () {
      expect(
        next(DateTime.utc(2027, 6, 1), total: null),
        DateTime.utc(2027, 6, 4, 14),
      );
    });

    test('cannot be told without a broadcast time or a full date', () {
      final now = DateTime.utc(2026, 11, 14);
      expect(next(now, time: null), isNull);
      expect(next(now, start: '2026-10'), isNull);
      expect(next(now, start: null), isNull);
    });

    test('none for a title finished or not a tv series', () {
      final now = DateTime.utc(2026, 11, 14);
      expect(next(now, airing: 'finished_airing'), isNull);
      expect(next(now, type: 'movie'), isNull);
    });

    test('with none out yet, the next one is the first', () {
      expect(
        findNextEpisode(
          aired: 0,
          startDate: '2026-10-02',
          broadcastTime: '23:00',
          total: 12,
        ),
        DateTime.utc(2026, 10, 2, 14),
      );
    });
  });

  group('days until', () {
    test('counts days on the calendar, not 24 hour spans', () {
      final now = DateTime(2026, 11, 14, 23, 50);
      expect(countDaysUntil(DateTime(2026, 11, 14, 23, 59), now), 0);
      expect(countDaysUntil(DateTime(2026, 11, 15, 0, 10), now), 1);
      expect(countDaysUntil(DateTime(2026, 11, 17, 9), now), 3);
    });

    test('a month or year boundary is one day', () {
      expect(
        countDaysUntil(DateTime(2027, 1, 1, 8), DateTime(2026, 12, 31, 22)),
        1,
      );
    });
  });
}
