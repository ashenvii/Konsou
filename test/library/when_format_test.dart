import 'package:flutter_test/flutter_test.dart';
import 'package:konsou/library/when_format.dart';

void main() {
  final now = DateTime(2026, 12, 22, 14, 5);

  test('a day is today, yesterday, or its date', () {
    expect(formatDay(DateTime(2026, 12, 22, 0, 1), now), 'Today');
    expect(formatDay(DateTime(2026, 12, 21, 23, 59), now), 'Yesterday');
    expect(formatDay(DateTime(2026, 12, 9), now), '9 December');
    expect(formatDay(DateTime(2025, 11, 30), now), '30 November 2025');
    expect(
      formatDay(DateTime(2026, 12, 21), now, inSentence: true),
      'yesterday',
    );
  });

  test('when is how long ago for an hour, then the day and time', () {
    String ago(Duration passed) => formatWhen(now.subtract(passed), now);
    expect(ago(const Duration(seconds: 59)), 'just now');
    expect(ago(const Duration(minutes: 1)), '1 minute ago');
    expect(ago(const Duration(minutes: 59)), '59 minutes ago');
    expect(ago(const Duration(minutes: 60)), 'today at 13:05');
    expect(ago(const Duration(hours: 15)), 'yesterday at 23:05');
  });

  test('a time ahead of the clock is not "ago"', () {
    expect(
      formatWhen(now.add(const Duration(minutes: 5)), now),
      'today at 14:10',
    );
  });

  test('a coming day is today, tomorrow, its name, then its date', () {
    // Tuesday
    expect(formatComingDay(DateTime(2026, 12, 22, 23), now), 'Today');
    expect(formatComingDay(DateTime(2026, 12, 23, 0, 5), now), 'Tomorrow');
    expect(formatComingDay(DateTime(2026, 12, 24), now), 'Thursday');
    expect(formatComingDay(DateTime(2026, 12, 28), now), 'Monday');
    expect(formatComingDay(DateTime(2026, 12, 29), now), '29 December');
    expect(formatComingDay(DateTime(2027, 1, 5), now), '5 January 2027');
  });

  test('a countdown gives its two largest parts', () {
    String left({int days = 0, int hours = 0, int minutes = 0, int s = 0}) =>
        formatCountdown(
          Duration(days: days, hours: hours, minutes: minutes, seconds: s),
        );
    expect(left(days: 2, hours: 4, minutes: 30), '2 d 4 h');
    expect(left(hours: 3, minutes: 12), '3 h 12 min');
    expect(left(minutes: 5), '5 min');
    expect(left(minutes: 4, s: 10), '5 min');
    expect(left(minutes: 59, s: 30), '1 h 0 min');
    expect(left(s: 20), '1 min');
    expect(
      describeCountdown(const Duration(days: 1, hours: 2)),
      '1 day 2 hours',
    );
  });
}
