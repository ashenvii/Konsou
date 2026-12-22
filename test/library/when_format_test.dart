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
}
