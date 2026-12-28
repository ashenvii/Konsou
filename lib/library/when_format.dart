import 'aired_episodes.dart';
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

const _dayNames = [
  'Monday',
  'Tuesday',
  'Wednesday',
  'Thursday',
  'Friday',
  'Saturday',
  'Sunday',
];

/// The day [time] falls on, for what is still to come: "Today", "Tomorrow",
/// "Friday" within the week, then "12 January", with the year when it is
/// another one.
String formatComingDay(DateTime time, DateTime now) {
  final local = time.toLocal();
  return switch (countDaysUntil(time, now)) {
    1 => 'Tomorrow',
    > 1 && < 7 => _dayNames[local.weekday - 1],
    _ => formatDay(local, now.toLocal()),
  };
}

/// How long [left] is, by its two largest parts: "2 d 4 h", "3 h 12 min",
/// "5 min". The last minute counts as a whole one.
String formatCountdown(Duration left) => _joinLeft(
  left,
  (days, hours) => '$days d $hours h',
  (hours, minutes) => '$hours h $minutes min',
  (minutes) => '$minutes min',
);

/// [formatCountdown] as a screen reader says it: "2 days 4 hours".
String describeCountdown(Duration left) => _joinLeft(
  left,
  (days, hours) =>
      '${formatCountOf(days, 'day')} ${formatCountOf(hours, 'hour')}',
  (hours, minutes) =>
      '${formatCountOf(hours, 'hour')} ${formatCountOf(minutes, 'minute')}',
  (minutes) => formatCountOf(minutes, 'minute'),
);

String _joinLeft(
  Duration left,
  String Function(int days, int hours) inDays,
  String Function(int hours, int minutes) inHours,
  String Function(int minutes) inMinutes,
) {
  final minutes = left.inSeconds <= 60 ? 1 : (left.inSeconds / 60).ceil();
  if (minutes >= 24 * 60) {
    return inDays(minutes ~/ (24 * 60), minutes ~/ 60 % 24);
  }
  return minutes >= 60
      ? inHours(minutes ~/ 60, minutes % 60)
      : inMinutes(minutes);
}
