import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/aired_episodes.dart';

/// A title's airing facts as MAL gives them; the defaults are a weekly tv
/// series of 12 that started on 2 October 2026.
class _Airing {
  const _Airing({
    this.airing = 'currently_airing',
    this.type = 'tv',
    this.start = '2026-10-02',
    this.time = '23:00',
    this.day = 'friday',
    this.total = 12,
  });

  final String airing;
  final String type;
  final String? start;
  final String? time;
  final String? day;
  final int? total;

  AiringSchedule get schedule => AiringSchedule(
    airingStatus: airing,
    mediaType: type,
    startDate: start,
    broadcastDay: day,
    broadcastTime: time,
    total: total,
  );
}

void main() {
  int? count(DateTime now, [_Airing title = const _Airing()]) =>
      title.schedule.countAired(now);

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
    expect(count(DateTime.utc(2027, 6, 1), const _Airing(total: null)), 35);
  });

  test('no broadcast time counts from midnight in Japan', () {
    expect(count(DateTime.utc(2026, 10, 1, 15), const _Airing(time: null)), 1);
    expect(
      count(DateTime.utc(2026, 10, 1, 14, 59), const _Airing(time: null)),
      0,
    );
  });

  test('nothing has aired of a title not aired yet', () {
    expect(
      count(DateTime.utc(2026, 11, 14), const _Airing(airing: 'not_yet_aired')),
      0,
    );
  });

  test('cannot be told for a finished title, another type or a loose date', () {
    final now = DateTime.utc(2026, 11, 14);
    expect(count(now, const _Airing(airing: 'finished_airing')), isNull);
    expect(count(now, const _Airing(type: 'ona')), isNull);
    expect(count(now, const _Airing(start: '2026-10')), isNull);
    expect(count(now, const _Airing(start: null)), isNull);
  });

  group('the next episode', () {
    // as the airing tag reads it: the episodes out, then the next one
    DateTime? next(DateTime now, [_Airing title = const _Airing()]) {
      final aired = count(now, title);
      return aired == null ? null : title.schedule.findNext(aired);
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
        next(DateTime.utc(2026, 10, 3), const _Airing(time: '01:30')),
        DateTime.utc(2026, 10, 8, 16, 30),
      );
    });

    test('none once the last episode is out', () {
      expect(next(DateTime.utc(2026, 12, 18, 14)), isNull);
      expect(next(DateTime.utc(2026, 12, 18, 13, 59)), isNotNull);
    });

    test('with no total the weeks go on', () {
      expect(
        next(DateTime.utc(2027, 6, 1), const _Airing(total: null)),
        DateTime.utc(2027, 6, 4, 14),
      );
    });

    test('cannot be told without a broadcast time or a full date', () {
      final now = DateTime.utc(2026, 11, 14);
      expect(next(now, const _Airing(time: null)), isNull);
      expect(next(now, const _Airing(start: '2026-10')), isNull);
      expect(next(now, const _Airing(start: null)), isNull);
    });

    test('none for a title finished or not a tv series', () {
      final now = DateTime.utc(2026, 11, 14);
      expect(next(now, const _Airing(airing: 'finished_airing')), isNull);
      expect(next(now, const _Airing(type: 'movie')), isNull);
    });

    test('with none out yet, the next one is the first', () {
      expect(
        const _Airing().schedule.findNext(0),
        DateTime.utc(2026, 10, 2, 14),
      );
    });
  });

  group('a first episode on another day than the rest', () {
    test('the ones after it come on the broadcast day', () {
      // out on Wednesday 30 September, then every Friday
      const early = _Airing(start: '2026-09-30');
      expect(count(DateTime.utc(2026, 9, 30, 14), early), 1);
      expect(count(DateTime.utc(2026, 10, 9, 13, 59), early), 1);
      expect(count(DateTime.utc(2026, 10, 9, 14), early), 2);
      expect(count(DateTime.utc(2026, 10, 16, 14), early), 3);
      expect(early.schedule.findNext(1), DateTime.utc(2026, 10, 9, 14));
      expect(early.schedule.findTime(1), DateTime.utc(2026, 9, 30, 14));
    });

    test('a slot past midnight, with the evening before as its start', () {
      const late = _Airing(day: 'saturday', time: '01:00');
      expect(late.schedule.findNext(1), DateTime.utc(2026, 10, 9, 16));
    });

    test('a day MAL does not name leaves it weekly', () {
      for (final day in ['other', null]) {
        final loose = _Airing(start: '2026-09-30', day: day);
        expect(
          loose.schedule.findNext(1),
          DateTime.utc(2026, 10, 7, 14),
          reason: '$day',
        );
      }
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
