import 'count_format.dart';
import 'row_labels.dart';

/// A clock time, "09:12".
String formatClock(DateTime time) =>
    '${'${time.hour}'.padLeft(2, '0')}:${'${time.minute}'.padLeft(2, '0')}';

/// The day of [time] as said on the day of [now]: "Today", "Yesterday",
/// "20 December", with the year when it is another one. [inSentence] writes
/// "today" and "yesterday" small.
String formatDay(DateTime time, DateTime now, {bool inSentence = false}) {
  // in utc a day is always 24 hours
  final day = DateTime.utc(time.year, time.month, time.day);
  final today = DateTime.utc(now.year, now.month, now.day);
  final year = time.year == now.year ? '' : ' ${time.year}';
  return switch (today.difference(day).inDays) {
    0 => inSentence ? 'today' : 'Today',
    1 => inSentence ? 'yesterday' : 'Yesterday',
    _ => '${time.day} ${formatMonth(time.month)}$year',
  };
}

/// When [time] was, inside a sentence: "just now", "2 minutes ago", then
/// "today at 09:12", "yesterday at 21:14", "20 December at 08:31".
String formatWhen(DateTime time, DateTime now) {
  final passed = now.difference(time);
  if (!passed.isNegative && passed.inHours < 1) {
    return passed.inMinutes < 1
        ? 'just now'
        : '${formatCountOf(passed.inMinutes, 'minute')} ago';
  }
  return '${formatDay(time, now, inSentence: true)} at ${formatClock(time)}';
}
