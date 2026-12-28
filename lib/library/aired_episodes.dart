const _japanOffset = Duration(hours: 9);

const _weekdays = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

/// When a title's episodes come out, worked out from what MAL gives of it. The
/// first is out on the start date. The ones after it come weekly on the
/// broadcast day, which is another one when a show began early or late.
class AiringSchedule {
  const AiringSchedule({
    required this.airingStatus,
    required this.mediaType,
    required this.startDate,
    required this.total,
    this.broadcastDay,
    this.broadcastTime,
  });

  final String? airingStatus;
  final String? mediaType;

  /// As MAL gives it: a full date, or only a year or a month.
  final String? startDate;
  final int? total;

  /// The day in Japan it airs on each week, "friday", or "other".
  final String? broadcastDay;

  /// The time of day in Japan it airs at, "23:00".
  final String? broadcastTime;

  /// Episodes out at [now], or null when it cannot be told; only a tv series
  /// still airing is counted. A title not aired yet has 0 out, or null with
  /// [zeroBeforeAiring] off, for a count of what can be watched yet.
  int? countAired(DateTime now, {bool zeroBeforeAiring = true}) {
    if (airingStatus == 'not_yet_aired') return zeroBeforeAiring ? 0 : null;
    if (airingStatus != 'currently_airing' || mediaType != 'tv') return null;
    final first = _timeOf(1);
    if (first == null) return null;
    if (now.isBefore(first)) return 0;
    final second = _timeOf(2)!;
    final aired = now.isBefore(second)
        ? 1
        : now.difference(second).inDays ~/ 7 + 2;
    return switch (total) {
      final total? when aired > total => total,
      _ => aired,
    };
  }

  /// When [episode] comes out. Null when it cannot be told: no broadcast time,
  /// or a start date without its day.
  DateTime? findTime(int episode) =>
      broadcastTime == null ? null : _timeOf(episode);

  /// When the next episode comes out once [aired] are out, null once the last
  /// one is.
  DateTime? findNext(int aired) => switch (total) {
    final total? when aired >= total => null,
    _ => findTime(aired + 1),
  };

  DateTime? _timeOf(int episode) {
    final start = startDate;
    // mal gives only a year or a month when the day is not known
    if (start == null || start.length != 10) return null;
    final first = DateTime.tryParse('${start}T${broadcastTime ?? '00:00'}:00Z');
    if (first == null) return null;
    var days = 7 * (episode - 1);
    final slot = _weekdays.indexOf(broadcastDay ?? '');
    // the broadcast day nearest a week after the first one
    if (episode > 1 && slot >= 0) {
      days += (slot + 1 - first.weekday + 3) % 7 - 3;
    }
    return first.add(Duration(days: days)).subtract(_japanOffset);
  }
}

/// Days on the local calendar from [now] to [when]: 0 later the same day, 1
/// the next day, however few hours away.
int countDaysUntil(DateTime when, DateTime now) =>
    _readDay(when).difference(_readDay(now)).inDays;

DateTime _readDay(DateTime time) {
  final local = time.toLocal();
  return DateTime.utc(local.year, local.month, local.day);
}

/// Out so far for a series on the air as MAL lists it inside another answer
/// (a search result, a related title). No broadcast time comes with it, so
/// the day's start stands in. Null for anything not on the air.
int? countAiredInListing(Map<String, dynamic> node, DateTime now) {
  final total = node['num_episodes'];
  return AiringSchedule(
    airingStatus: node['status'] as String?,
    mediaType: node['media_type'] as String?,
    startDate: node['start_date'] as String?,
    total: total is int && total > 0 ? total : null,
  ).countAired(now, zeroBeforeAiring: false);
}
